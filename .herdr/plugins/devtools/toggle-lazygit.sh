#!/usr/bin/env bash
# Bound to prefix+g. First press spawns a lazygit pane and zooms it in;
# later presses just zoom-toggle the same still-running pane (no respawn).
# One lazygit per workspace, since it's tied to that workspace's repo cwd.
set -euo pipefail

state_file="$HERDR_PLUGIN_STATE_DIR/lazygit_pane_${HERDR_WORKSPACE_ID}"
bin="$HERDR_BIN_PATH"

if [[ -f "$state_file" ]]; then
  id="$(cat "$state_file")"
  if "$bin" pane get "$id" >/dev/null 2>&1; then
    "$bin" pane zoom "$id" --toggle >/dev/null
    exit 0
  fi
  rm -f "$state_file"
fi

cwd="$(echo "$HERDR_PLUGIN_CONTEXT_JSON" | jq -r '.workspace_cwd // empty')"
open_args=(plugin pane open --plugin "$HERDR_PLUGIN_ID" --entrypoint lazygit --placement zoomed --focus)
[[ -n "$cwd" ]] && open_args+=(--cwd "$cwd")

id="$("$bin" "${open_args[@]}" | jq -r '.result.plugin_pane.pane.pane_id')"
echo "$id" > "$state_file"
