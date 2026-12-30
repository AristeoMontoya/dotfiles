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
#  - Every zellij call runs in the background with a ~2s limit (zsh/zselect is a
#    builtin sleep, there is no portable `timeout`): a wedged session server just
#    drops out of that cycle instead of hanging the refresh and, with it, every
#    other instance waiting on the lock.
#  - The lock is judged by its own age and holds its owner's pid, so a slow or
#    stuck refresh isn't taken over early and a takeover isn't undone by the
#    previous owner's exit.
zmodload zsh/datetime
zmodload zsh/zselect
zmodload -F zsh/files b:mkdir b:mv b:rm b:rmdir 2>/dev/null
zmodload -F zsh/stat b:zstat 2>/dev/null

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
# A lock left behind by a killed run is cleared once the lock itself is old.
if ! mkdir $lock 2>/dev/null; then
	zstat -A lock_mtime +mtime -- $lock 2>/dev/null
	if ((${#lock_mtime} && EPOCHSECONDS - lock_mtime[1] < STALE_LOCK)); then
		print -r -- $cached
		exit
	fi
	rm -rf -- $lock 2>/dev/null
	if ! mkdir $lock 2>/dev/null; then
		print -r -- $cached
		exit
	fi
fi
: >$lock/$$

typeset -a pids killed
cleanup() {
	((${#pids})) && kill $pids 2>/dev/null
	# After a takeover the lock (and our pid file) is gone or belongs to someone else
	[[ -e $lock/$$ ]] && rm -rf -- $lock
}
trap cleanup EXIT

# Waits for the background queries, killing whatever is still running after ~2s
wait_queries() {
	local i p
	killed=()
	for ((i = 0; i < 40; i++)); do
		for p in $pids; do
			kill -0 $p 2>/dev/null || pids=(${pids:#$p})
		done
		((${#pids})) || return
		zselect -t 5
	done
	killed=($pids)
	kill $pids 2>/dev/null
	pids=()
}

# Query output goes to files inside the lock dir, which the cleanup removes
zellij list-sessions --no-formatting >$lock/sessions 2>/dev/null &
pids=($!)
wait_queries

all=
typeset -A pid_of
n=0
if ((!${#killed})); then
	for line in ${(f)"$(<$lock/sessions)"}; do
		[[ $line == *"(EXITED"* ]] && continue
		((n++))
		# "<name> [Created ... ago] (current)": names can contain spaces
		zellij --session ${line%% \[Created *} action list-panes --all --json >$lock/panes$n 2>/dev/null &
		pids+=($!)
		pid_of[$n]=$!
	done
	wait_queries
fi

for ((i = 1; i <= n; i++)); do
	((${killed[(Ie)${pid_of[$i]}]})) && continue
	panes=$(<$lock/panes$i 2>/dev/null)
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
