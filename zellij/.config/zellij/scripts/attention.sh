#!/bin/zsh -f
# Prints the zellij 0.46 attention counts (panes that need you, failed, done) as
# zjstatus-styled segments (#[fg=...]) for the command widget; zero counts are skipped.
#
# zjstatus runs this from every instance (one per tab of every session), so the
# cost is kept at the process level, which is what endpoint security scanners
# hook into:
#  - zsh instead of sh: $EPOCHSECONDS and the files module's mkdir/mv/rmdir are
#    builtins, so the cache and lock below don't launch anything (macOS ships
#    zsh, but bash 3.2 has neither a clock variable nor a builtin mkdir).
#  - Results are cached for a few seconds and shared by every instance, so the
#    work is done once per interval no matter how many tabs are open.
#  - Exited (resurrectable) sessions are skipped instead of queried; they only
#    answer with a plain-text error.
#  - A single jq runs over all sessions; non-JSON answers are dropped by a
#    pattern check instead of one jq -e per session.
# Every session is queried by name instead of relying on $ZELLIJ_SESSION_NAME,
# since commands run by the plugin don't get a reliable session environment.
zmodload zsh/datetime
zmodload -F zsh/files b:mkdir b:mv b:rmdir 2>/dev/null

readonly TTL=4 # keep below command_attention_interval so one instance refreshes per cycle
readonly STALE_LOCK=30
cache=${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/zellij-attention.cache
lock=$cache.lock

cached_at=0 cached=
if [[ -r $cache ]]; then
	{
		IFS= read -r cached_at
		IFS= read -r cached
	} <$cache
	[[ $cached_at == <-> ]] || cached_at=0
fi

if ((EPOCHSECONDS - cached_at < TTL)); then
	print -r -- $cached
	exit
fi

# Another instance is refreshing: serve the previous result rather than pile on.
# A lock left behind by a killed run is cleared once the cache is clearly outdated.
if ! mkdir $lock 2>/dev/null; then
	if ((EPOCHSECONDS - cached_at < STALE_LOCK)); then
		print -r -- $cached
		exit
	fi
	rmdir $lock 2>/dev/null
	mkdir $lock 2>/dev/null
fi
trap 'rmdir $lock 2>/dev/null' EXIT

all=
for line in ${(f)"$(zellij list-sessions --no-formatting 2>/dev/null)"}; do
	[[ $line == *"(EXITED"* ]] && continue
	# "<name> [Created ... ago] (current)": names can contain spaces
	panes=$(zellij --session ${line%% \[Created *} action list-panes --all --json 2>/dev/null)
	[[ $panes == \[* ]] && all+=$panes$'\n'
done

result=
if [[ -n $all ]]; then
	result=$(jq -rs '
		[.[][] | .attention | select(.muted | not) | .status] as $statuses
		| def seg($status; $color; $icon):
			($statuses | map(select(. == $status)) | length) as $n
			| if $n > 0 then "#[fg=\($color),bg=#454C59] \($icon) \($n) " else "" end;
		seg("NeedsYou"; "#FF8C00"; "●")
		+ seg("Failed"; "#E06C75"; "✗")
		+ seg("Done"; "#98C379"; "✓")
	' <<<$all)
fi

# Write aside and rename so readers never see a half-written cache
print -r -- "$EPOCHSECONDS"$'\n'"$result" >|$cache.$$ && mv -f $cache.$$ $cache
print -r -- $result
