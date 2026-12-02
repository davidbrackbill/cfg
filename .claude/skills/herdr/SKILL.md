---
name: herdr
description: Control Herdr panes, tabs, and agents, or start and message an agent in another tab with herdr-send. Use when the user mentions Herdr, or asks you to run, spawn, or hand work to another agent, worker, tester, or model (e.g. "have a haiku agent try to break it", "run a sonnet tester"), since headless `claude -p` is blocked here.
---

# Herdr

Check you are in Herdr first, and stop if not: `test "${HERDR_ENV:-}" = 1`. For other commands, run `herdr --help` or a group like `herdr agent`. Never run bare `herdr`.

## Start or message an agent

Use `herdr-send` (on PATH, not a `herdr` subcommand). It finds or creates the workspace and tab by label, starts the agent, sends the prompt, and waits. Run it again with the same labels to send a follow-up.

```bash
herdr-send <workspace> <tab> "<message>" [--cwd DIR] [--model MODEL] [--kind claude|codex|...] [--timeout SEC]
```

- Put a long brief in a file and send "Read <file> and do what it says."
- Use the current workspace's label (`herdr pane current`, then `herdr workspace get <id>`), not a new workspace.
- A timeout means the agent is still working, not that it failed.

## Watch an agent

- While it works, read it with `herdr agent read <pane> --source visible`. Once it is `idle` or `done`, use `--source recent-unwrapped --lines 120`.
- To get told when it finishes, run a Bash `run_in_background` loop that exits when `herdr pane get <pane>` shows `agent_status` as `idle` or `done`. Foreground sleep and Monitor polling are blocked by a hook.

## Rules

- Don't move the user's focus, split panes, or create workspaces or worktrees unless asked.
- Don't close tabs or panes you didn't create.
- Never run `herdr server stop`.
