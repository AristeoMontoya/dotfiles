#!/bin/sh
# Prints the zellij 0.46 attention counts (panes that need you, failed, done) as
# zjstatus-styled segments (#[fg=...]) for the command widget; zero counts are skipped.
# Every session is queried by name instead of relying on $ZELLIJ_SESSION_NAME,
# since commands run by the plugin don't get a reliable session environment.
# Session names can contain spaces, and exited sessions answer with a plain-text
# error instead of JSON, so anything that isn't valid JSON is dropped.
zellij list-sessions --no-formatting --short 2>/dev/null | while IFS= read -r session; do
	panes=$(zellij --session "$session" action list-panes --all --json 2>/dev/null)
	if printf '%s' "$panes" | jq -e . >/dev/null 2>&1; then
		printf '%s\n' "$panes"
	fi
done | jq -rs '
	[.[][] | .attention | select(.muted | not) | .status] as $statuses
	| def seg($status; $color; $icon):
		($statuses | map(select(. == $status)) | length) as $n
		| if $n > 0 then "#[fg=\($color),bg=#454C59] \($icon) \($n) " else "" end;
	seg("NeedsYou"; "#FF8C00"; "●")
	+ seg("Failed"; "#E06C75"; "✗")
	+ seg("Done"; "#98C379"; "✓")
'
