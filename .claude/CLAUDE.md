# Global Memory

## Working Style

If my message is a question, answer it and stop; don't edit, push, or publish in the same turn. Before a new data model, a new module, or a sizeable change, describe the design in a few sentences and wait for my OK. Report findings in chat before writing a document, artifact, or PR.

If you recommend an option that is local and reversible (an edit on a branch, a test run, a local commit), do it and tell me; ask only when it's outward-facing, destructive, or a real trade-off.

Start new work in a fresh worktree off an up-to-date main; never commit on main.

When we defer something ("later", "out of scope"), log it as a shadow task (`add_tasks`) with the repo and a one-line why, and tell me its id.

When I ask to see long text (prompts, drafts, instructions), write it to the scratchpad and open it in `nvim` in a new herdr tab instead of printing it.

## Code Changes

Make the smallest change that does what was asked; don't widen scope unless I ask. Prefer an existing library or helper over new code. Before committing, check `git diff --shortstat`; if the diff is several times what the request implies, stop and say why. Don't write code comments.

Before reporting a change done, run it the way a user would (start the server or CLI and exercise the changed path) and say what you ran. If you can't, say what is untested.

## Explanations

Answer in plain prose: no headers, bold, or nested bullets unless I ask. Lead with the answer and keep it under about 120 words by default. Use tables only to compare three or more items.

## Dev Setup

- **`~/init.sh`** — personal machine bootstrap script (dotfiles + brew installs). Add tools here when setting up work infrastructure that should be replicable on a new machine install.
- **`~/.cfg`** — bare git repo tracking dotfiles (including `~/.claude/settings.json` and `~/.claude/skills/`). Use `git --git-dir=$HOME/.cfg --work-tree=$HOME` to manage, or the `cfg` shell function (`cfgl` opens it in lazygit).

## Docker (macOS)

Using **Docker Desktop**. The `docker`/`docker compose` CLIs talk to whatever daemon is running; Desktop just supplies the Linux VM. **Colima is installed as a Desktop-free fallback** (`brew install colima docker docker-compose`; `colima start --cpu 4 --memory 8`).

**When Docker Desktop hangs** (`docker ps` blocks forever, no daemon socket):
- Cause: a half-started backend — `com.docker.backend` is running but the VM never booted, and stale `*.sock` files from a prior instance remain. A force-kill (`killall Docker`) is what *leaves* this orphaned state, so don't lead with it.
- Diagnose: `~/Library/Containers/com.docker.docker/Data/log/host/com.docker.virtualization.log` — a recent "running VM" line means the VM booted; its absence means it didn't. Stale sockets live in `Data/*.sock` and `~/.docker/run/docker.sock`.
- Clean-restart fix (this reliably works):
  1. `osascript -e 'quit app "Docker Desktop"'` (graceful first)
  2. `pkill -9 -f com.docker.backend` (kills the `--autostart` backend; leave root `com.docker.vmnetd`), confirm 0 stragglers
  3. `rm -f ~/Library/Containers/com.docker.docker/Data/*.sock ~/.docker/run/docker.sock`
  4. `open -a Docker`, then poll `docker ps` (~30–40s to come up)
- If it stalls twice, switch to Colima rather than fighting Desktop.

## Runtime Management

- **mise** manages node (and other runtimes except Go). Use `mise install node@lts && mise use -g node@lts`. Do NOT use brew for node/python/ruby.
- **Go** is the standard Homebrew `go` with `GOTOOLCHAIN=auto`, which fetches the toolchain a `go.mod` asks for. Do NOT use mise or goenv for Go.
- pnpm globals install via `pnpm add -g <pkg>` after mise node is active. Do NOT use `npm install -g`.

## Skills

Skills live in `~/.claude/skills/<name>/SKILL.md` and are invoked as `/<name>`. Each `SKILL.md` has a YAML frontmatter block (`name`, `description`, `argument-hint`) followed by step-by-step instructions for Claude to follow when the skill is triggered. Skills are tracked in `~/.cfg`.

To create a new skill:
1. `mkdir ~/.claude/skills/<name>`
2. Write `~/.claude/skills/<name>/SKILL.md` with frontmatter + instructions
3. Track it: `cfg add ~/.claude/skills/<name>/SKILL.md && cfg commit`

## MCP Servers

Prefer MCP tools over other methods for these services:
- **Jira / Confluence** — use `claude_ai_Atlassian_MCP`
- **GitHub** — use `github` MCP (PRs, issues, diffs)
- **Slack** — use `claude_ai_Slack` MCP; `ld research` only as a fallback

## Jira CLI (`jira`)

Installed via brew (`ankitpokhrel/jira-cli/jira-cli`). Useful for creating/editing issues from the terminal.

```bash
jira issue list -p MTRX                  # list issues in MTRX project
jira issue view MTRX-123                 # view issue details
jira issue create -p MTRX               # create issue (interactive)
jira issue edit MTRX-123                # edit issue
jira issue move MTRX-123 "In Progress"  # transition issue
jira issue comment add MTRX-123         # add comment
jira open MTRX-123                      # open in browser
```

Config: `~/.config/.jira/.config.yml`

## ld CLI (Internal Tools)

See [`~/.claude/ld-tools.md`](.claude/ld-tools.md) for full usage.

## Pull Requests

By default, commit as you go in logical commits on a branch (never on main), then push, open a draft PR, and open it in my browser (`gh pr view --web`). Watch CI and bot review comments in the background, fix failures and valid findings, and tell me which findings you dismissed. When I ask for local commits only, don't push. Ask before marking a PR ready for review, merging, force-pushing, or pushing to someone else's branch.

Keep PR descriptions to about 500 characters including the attribution line; go up to 1200 for multi-part or stacked PRs. When updating an existing description, edit around my wording. Put the ticket and the thread that motivated the change in Why.

Use this format, as in https://github.com/launchdarkly/gonfalon/pull/76843:

```
## Why

<the problem or motivation, one or two sentences; a `> [!NOTE]` callout for open questions>

## Details

<what changed, briefly>

<attribution line>
```

## Testing Practices

When testing code changes, always add test cases to the project's existing test directory rather than creating temporary test files. This ensures:
- Changes are persisted and can be reviewed
- Tests are discoverable and maintainable
- The test suite grows with the codebase
- Other developers can understand what was being tested

Do NOT create random temp testers or one-off test files in `/tmp/` unless explicitly requested.
