---
name: handoff
description: Hand a running piece of work over to another agent in a herdr tab. A script extracts the session's state (git, todos, compaction summary, recent prompts, last message) from its transcript, starts a worker on the same model in a new tab, and points it at that context and the transcript. Use when asked to hand off, hand over, pass the work to another worker, or continue in a fresh agent.
argument-hint: "<topic> [model] [--close]"
---

# Handoff

The handoff is deterministic: `handoff.py` builds the worker's context from this session's transcript and git, so
don't write a handoff file or summarize the conversation yourself.

Arguments: `<topic>` names the work and the tab. `[model]` overrides the worker's model; by default it runs the same
model as this session. `--close` (or the user saying "then close yourself") closes this session at the very end. If
the topic is missing, take it from the work in progress.

## 1. Run the script

```bash
python3 ~/.claude/skills/handoff/handoff.py <topic> [--model <model>] [--next "<one line>"] [--cwd <dir>]
```

Pass `--next` only when the next step isn't already clear from the last few prompts and your last message, for
example when the user just told you what the worker should do. Commit or note anything that exists only in your
head first: the script can only hand over what is in the transcript, git, or the todo list. If a cron job or other
session-only schedule belongs to the work, cancel it (CronDelete) and say so in `--next`, because it will not survive.

The script writes `~/.claude/handoffs/<session-id>.md`, opens a herdr tab in the session's working directory,
starts `claude` on the chosen model, and sends a prompt that begins with
`<agent-prompt from="<session-id>" via="handoff"/>` so tools reading the transcript can tell it apart from the user's own prompts. It
prints JSON with the tab, pane, context file and whether the worker started. Outside herdr it prints the command
for the user to run instead. `--dry-run` writes the context file and prints the prompt without starting anything.

To message the worker again, or to start one without the script, use `~/.claude/skills/herdr/herdr-send <workspace>
<tab> "<message>" [--cwd <dir>] [--model <model>]`. It finds or creates the workspace and tab by label, starts the
agent if none is running, submits the prompt, and prints one line (`sent to ws/tab (pane): done`, or `failed: <code>`).

If `started` is false, check the pane (`herdr agent read <pane> --source recent-unwrapped --lines 40`) and send
`herdr agent send-keys <pane> Enter` if the prompt is sitting unsubmitted. Never answer the worker's permission
prompts for the user. Focus the tab (`herdr tab focus <tab>`) only when the user says they will operate it.

## 2. Close out

Tell the user in a few lines: the tab label, the context file, and anything left running or unfinished. Then, only
if asked to close, close this session's own pane as the last action (`herdr pane close "$HERDR_PANE_ID"`), because
the summary will not be seen afterwards.
