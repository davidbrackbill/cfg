---
name: herdr
description: Control Herdr panes, tabs, and agents, or start and message an agent in another tab with herdr-send. Use only when the user mentions Herdr.
---

# Herdr

Check you are in Herdr first, and stop if not: `test "${HERDR_ENV:-}" = 1`. For other commands, run `herdr --help` or a group like `herdr agent`. Never run bare `herdr`.

## Start or message an agent

Use `herdr-send` (on PATH, not a `herdr` subcommand). It finds or creates the workspace and tab by label, starts the agent, sends the prompt, and waits. Run it again with the same labels to send a follow-up.

```bash
herdr-send <workspace> <tab> "<message>" [--cwd DIR] [--model MODEL] [--kind claude|codex|...] [--timeout SEC]
```

Read the reply with `herdr agent read <pane> --source recent-unwrapped --lines 120`. `idle` and `done` both mean finished.

## Rules

- Don't move the user's focus, split panes, or create workspaces or worktrees unless asked.
- Don't close tabs or panes you didn't create.
- Never run `herdr server stop`.
