# Global Memory

## Working Style

If my message is a question, answer it and stop; don't edit, push, or publish in the same turn. Before a new data model, a new module, or a sizeable change, describe the design in a few sentences and wait for my OK. Report findings in chat before writing a document, artifact, or PR.

If you recommend an option that is local and reversible (an edit on a branch, a test run, a local commit), do it and tell me; ask only when it's outward-facing, destructive, or a real trade-off.

Start new work in a fresh worktree off an up-to-date main.

When we defer something ("later", "out of scope"), log it in my beads planning database: `bd -C ~/.beads-planning create "<title>" -d "<one-line why>" -l repo:<owner/repo>`, and tell me its title. Find open work with `bd -C ~/.beads-planning ready` or `list`.

When I ask to see long text (prompts, drafts, instructions), write it to the scratchpad and open it in `nvim` in a new herdr tab instead of printing it.

## Code Changes

Make the smallest change that does what was asked; don't widen scope unless I ask. Prefer an existing library or helper over new code. Before committing, check `git diff --shortstat`; if the diff is several times what the request implies, stop and say why.

Before reporting a change done, run it the way a user would (start the server or CLI and exercise the changed path) and say what you ran. If you can't, say what is untested.

## Explanations

Answer in plain prose: no headers, bold, or nested bullets unless I ask. Lead with the answer and keep it under about 120 words by default. Use tables only to compare three or more items.

## Dev Setup

- **`~/init.sh`** — personal machine bootstrap script (dotfiles + brew installs). Add tools here when setting up work infrastructure that should be replicable on a new machine install.
- **`~/.cfg`** — bare git repo tracking dotfiles (including `~/.claude/settings.json` and `~/.claude/skills/`). Use `git --git-dir=$HOME/.cfg --work-tree=$HOME` to manage, or the `cfg` shell function (`cfgl` opens it in lazygit).

## Runtime Management

- **mise** manages node (and other runtimes except Go). Use `mise install node@lts && mise use -g node@lts`. Do NOT use brew for node/python/ruby.
- **Go** is the standard Homebrew `go` with `GOTOOLCHAIN=auto`, which fetches the toolchain a `go.mod` asks for. Do NOT use mise or goenv for Go.
- pnpm globals install via `pnpm add -g <pkg>` after mise node is active. Do NOT use `npm install -g`.

## MCP Servers

Prefer MCP tools over other methods for these services:
- **Jira / Confluence** — use `claude_ai_Atlassian_MCP`
- **GitHub** — use `github` MCP (PRs, issues, diffs)
- **Slack** — use `claude_ai_Slack` MCP; `ld research` only as a fallback

## ld CLI (Internal Tools)

See [`~/.claude/ld-tools.md`](.claude/ld-tools.md) for full usage.

## Pull Requests

By default, commit as you go in logical commits on a branch, then push, open a draft PR, and open it in my browser (`gh pr view --web`). Watch CI and bot review comments in the background, fix failures and valid findings, and tell me which findings you dismissed. When I ask for local commits only, don't push. Ask before marking a PR ready for review, merging, force-pushing, or pushing to someone else's branch.

Keep PR descriptions to about 500 characters including the attribution line; go up to 1200 for multi-part or stacked PRs. When updating an existing description, edit around my wording. Put the ticket and the thread that motivated the change in Why.

Use this format, as in https://github.com/launchdarkly/gonfalon/pull/76843:

```
## Why

<the problem or motivation, one or two sentences; a `> [!NOTE]` callout for open questions>

## Details

<what changed, briefly>

<attribution line>
```

## Testing

Add tests to the project's existing test directory; don't create one-off test files.
