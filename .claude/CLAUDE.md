# Global Memory

## Working Style

- If my message is a question, answer it and stop: no edits, pushes, or publishing in the same turn.
- Before a new data model, module, or sizeable change, describe the design in a few sentences and wait for my OK. Report findings in chat before writing a doc, artifact, or PR.
- Local, reversible options (branch edit, test run, local commit): do it and tell me. Ask only when it's outward-facing, destructive, or a real trade-off.
- New work starts in a fresh worktree off an up-to-date main.
- Deferred work ("later", "out of scope"): log it with `bd -C ~/.beads-planning create "<title>" -d "<one-line why>" -l repo:<owner/repo>` and tell me the title. Open work: `bd -C ~/.beads-planning ready` or `list`.
- Long text (prompts, drafts, instructions): write it to the scratchpad and open it in `nvim` in a new herdr tab instead of printing it.

## Code Changes

- Make the smallest change that does what was asked; don't widen scope unless I ask. Prefer an existing library or helper over new code.
- Before committing, check `git diff --shortstat`. If it's several times what the request implies, stop and say why.
- Before calling a change done, run it the way a user would and say what you ran. Say what is untested.

## Explanations

Plain prose: no headers, bold, or nested bullets unless I ask. Lead with the answer, under about 120 words by default. Tables only to compare three or more items.

## Setup

- `~/init.sh`: personal bootstrap (dotfiles, brew). Add tools here when setting up work infrastructure that should be replicable on a new machine install.
- `~/.cfg`: bare dotfiles repo, including `~/.claude/settings.json` and `~/.claude/skills/`. Use `git --git-dir=$HOME/.cfg --work-tree=$HOME`, or the `cfg` function (`cfgl` opens lazygit).
- Runtimes: mise manages node and every runtime except Go (`mise install node@lts && mise use -g node@lts`; never brew for node, python, or ruby). Go is Homebrew `go` with `GOTOOLCHAIN=auto`, which fetches the toolchain a `go.mod` asks for; no mise or goenv. pnpm globals: `pnpm add -g`, never `npm install -g`.

## MCP Servers

Prefer MCP tools over other methods for these services:
- Jira and Confluence: `claude_ai_Atlassian_MCP`
- GitHub: `github` MCP (PRs, issues, diffs)
- Slack: `claude_ai_Slack` MCP; `ld research` only as a fallback

## ld CLI

See `~/.claude/ld-tools.md` for full usage.

## Pull Requests

- Commit as you go in logical commits on a branch, push, open a draft PR, then `gh pr view --web`. Watch CI and bot reviews in the background, fix failures and valid findings, and tell me which findings you dismissed.
- Local commits only when I ask: don't push. Ask before marking ready, merging, force-pushing, or pushing to someone else's branch.
- Description: about 500 characters including attribution; up to 1200 for multi-part or stacked PRs. When updating, edit around my wording. Put the ticket and motivating thread in Why. Use a `> [!NOTE]` callout for open questions.
- Format, as in https://github.com/launchdarkly/gonfalon/pull/76843:

```
## Why

<problem or motivation, one or two sentences>

## Details

<what changed, briefly>

<attribution line>
```

## Testing

Add tests to the project's existing test directory. Don't create one-off test files.
