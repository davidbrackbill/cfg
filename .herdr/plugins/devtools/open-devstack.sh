#!/usr/bin/env bash
# Bound to prefix+d. One-off: always opens a fresh tab, no toggle/dedup.
# Don't pass --cwd here: it overrides the pane's OS-level cwd, which breaks
# resolving devstack.sh's relative path (herdr spawns it as `bash devstack.sh`
# relative to the plugin dir). devstack.sh cd's to the target dir itself.
set -euo pipefail

"$HERDR_BIN_PATH" plugin pane open --plugin "$HERDR_PLUGIN_ID" --entrypoint devstack --placement tab --focus >/dev/null
