#!/usr/bin/env bash
# Root pane of the "devstack" tab. Splits off a sibling for the second
# command, then runs the first command in this pane. Both run in the
# workspace's cwd (herdr opens this pane with --cwd already applied).
set -euo pipefail

cwd="$(echo "$HERDR_PLUGIN_CONTEXT_JSON" | jq -r '.workspace_cwd // empty')"

CONFIG_FILE="$HERDR_PLUGIN_CONFIG_DIR/config.toml"
[[ -f "$CONFIG_FILE" ]] || CONFIG_FILE="$HERDR_PLUGIN_ROOT/config.toml"

cmds_json=$(yq -p toml -o json "$CONFIG_FILE" | jq -c '.devstack_commands // []')
cmd1=$(echo "$cmds_json" | jq -r '.[0] // empty')
cmd2=$(echo "$cmds_json" | jq -r '.[1] // empty')

if [[ -n "$cmd2" ]]; then
  split_args=(pane split "$HERDR_PANE_ID" --direction right --no-focus)
  [[ -n "$cwd" ]] && split_args+=(--cwd "$cwd")
  sibling="$("$HERDR_BIN_PATH" "${split_args[@]}" | jq -r '.result.pane.pane_id')"
  "$HERDR_BIN_PATH" pane run "$sibling" "$cmd2"
fi

[[ -n "$cwd" ]] && cd "$cwd"

if [[ -n "$cmd1" ]]; then
  exec bash -c "$cmd1"
fi
