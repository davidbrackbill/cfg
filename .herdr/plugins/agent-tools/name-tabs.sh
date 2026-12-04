#!/usr/bin/env bash
# On any pane title change, rename each agent tab to its session title.
# A tab is only touched while its label is still a default number/dot or the
# name we set last; anything you rename by hand is left alone.
set -euo pipefail
state="${HERDR_PLUGIN_STATE_DIR:?}/names.json"
[ -f "$state" ] || echo '{}' > "$state"

labels=$(herdr tab list | jq -c '[.result.tabs[] | {key: .tab_id, value: .label}] | from_entries')
herdr agent list | jq -r '.result.agents | unique_by(.tab_id)[] | select((.terminal_title_stripped // "") != "") | [.tab_id, .terminal_title_stripped] | @tsv' |
while IFS=$'\t' read -r tab title; do
  [ "$title" = "Claude Code" ] && continue
  max="${TAB_NAME_MAX:-24}"
  short=""
  for w in $title; do
    next="${short:+$short }$w"
    [ "${#next}" -le "$max" ] || break
    short="$next"
  done
  # drop dangling connector words left at the end
  while [[ "$short" =~ ^(.+)\ (and|or|the|a|an|of|to|for|in|on|with|vs)$ ]]; do short="${BASH_REMATCH[1]}"; done
  title="${short:-${title:0:$max}}"
  cur=$(jq -r --arg t "$tab" '.[$t] // empty' <<< "$labels")
  last=$(jq -r --arg t "$tab" '.[$t] // empty' "$state")
  if [[ "$cur" =~ ^[0-9.]*$ ]] || [ "$cur" = "$last" ] || [ "$cur" = "$title" -a -z "$last" -a "${HERDR_ADOPT:-}" = 1 ]; then
    [ "$cur" = "$title" ] || herdr tab rename "$tab" "$title" >/dev/null
    jq --arg t "$tab" --arg n "$title" '.[$t]=$n' "$state" > "$state.tmp" && mv "$state.tmp" "$state"
  fi
done
