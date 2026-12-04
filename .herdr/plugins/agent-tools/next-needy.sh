#!/usr/bin/env bash
# Focus the next blocked agent after the current one (wrapping); if none, the
# next done (finished, unseen) agent; if none, stay put.
set -euo pipefail
agents=$(herdr agent list | jq -c '.result.agents')
for status in blocked done; do
  target=$(jq -r --arg s "$status" '
    (map(.focused) | index(true) // -1) as $i
    | . as $a | ($a | length) as $n
    | [range(1; $n + 1) | $a[(($i + .) % $n)]]
    | map(select(.agent_status == $s and (.focused | not))) | first | .pane_id // empty
  ' <<< "$agents")
  if [ -n "$target" ]; then herdr agent focus "$target" >/dev/null; exit 0; fi
done
herdr notification show "No blocked or done agents" --position bottom-right --sound none >/dev/null
