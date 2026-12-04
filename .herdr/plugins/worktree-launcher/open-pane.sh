#!/usr/bin/env bash
# Bound to prefix+w. Actions don't get a pty, so this just opens the "new"
# pane entrypoint (launch.sh), which does the interactive fzf/read work.
set -euo pipefail

"$HERDR_BIN_PATH" plugin pane open \
  --plugin "$HERDR_PLUGIN_ID" \
  --entrypoint new \
  --placement overlay \
  --focus
