---
name: review-turns
description: Review my human turns across Claude Code sessions over a time window and write a report of evidence-backed proposals for guidance, hooks, scripts or settings that would have removed the need for me to step in. Use when asked to review turns, sessions, step-ins or interruptions.
---

# Guide: review human turns

Fill in `<window>` (e.g. `7d`) and `<date>` (today, `YYYY-MM-DD`) before handing this to a reviewer.

## Goal

Find where the user's interactions with Claude Code sessions could have been encoded into the system (guidance,
rules, hooks, scripts, permission settings, decision models) instead of depending on the user stepping in. The
output is a report of concrete, evidence-backed proposals. This is a read-only review.

## Data

`~/db/borg/tools/turns --since <window>` prints every turn as a JSON line, oldest first per session (`--kind`
filters; pass session ids to limit it). Kinds: `prompt` (typed while Claude waited), `queued` (typed while Claude
worked), `answer` (AskUserQuestion), `rejection` (rejected tool call or plan), `handoff` (a handoff script started the
session, not the user; `from_session` names the session it came from).
Each has `path` and `line` into the session transcript JSONL, `cwd` and `branch` (group turns into work items by
these), plus derived fields: `tools` Claude ran since the previous turn, `stopped` / `stopped_after` (user interrupted
Claude, seconds in), `reply_seconds` (Claude's last message to this turn), `api_error`, `excerpt` (first 200 chars),
`replaced` (the user sent another prompt before Claude replied, so Claude never saw this one). Fields at their default
are omitted. Compaction summaries are already excluded. Use `git log` in a turn's `cwd` for the commits and
`gh pr list --head <branch>` for the PRs behind a work item.

Read the transcript around a turn's line (the preceding assistant messages, and what happened after) whenever the
excerpt and derived fields are not enough to judge it. Use the user's global `~/.claude/CLAUDE.md`, project
CLAUDE.md files and `~/.claude/skills/` to tell whether guidance already existed and was ignored versus missing.

## Draft taxonomy (test it, don't trust it)

Interjections (the user changed direction):
- unique-interjection: only the user could have supplied this (new intent, taste, information Claude couldn't have)
- common-interjection: a rule, script or decision model could have supplied it (a repeated correction or preference)

Approvals (the user let something proceed):
- pass-through: no decision at all; Claude should simply have continued
- mild-approval: a deterministic rule or a small decision model could have decided
- model-approval: a helper model with context could have decided
- human-approval: genuinely needed the user

Also seen in the data: accidental stops (stop, then "keep going" within seconds), retries after API errors, MCP
reconnects, and queued add-ons. Skip `handoff` turns and count a `replaced` turn together with the prompt that
replaced it. Say where these fit or what classes are missing,
and whether the two-axis view (kind of turn × who had to decide) holds up better than six flat classes.

## Method

Do every step yourself; don't spawn subagents.

1. Group the turns into work items by `cwd` and `branch`, then work through them in batches,
   classify every turn with a one-line reason, and for each turn not unique-interjection or human-approval name what
   would have removed the need for the user, with evidence as `path:line`.
   A turn often mixes a question or new intent with a correction ("open the PR. Also, why did he…?"): label it by
   its main intent, add the secondary code, and don't count its whole wait toward a rule.
2. Synthesize: group findings across work items into proposals, merging repeats. Prioritize by how many turns and
   how much user time (`reply_seconds`, stops) each would remove.
3. Spot-check a sample of your own classifications against the transcripts before relying on them.

## Output

Write the report to `~/.borg/reviews/<date>-<window>.md`, with per-turn labels in `~/.borg/reviews/<date>-<window>-labels.jsonl`:

1. Summary: counts per class and kind, and the share of turns that were avoidable.
2. Taxonomy findings: what fit, what didn't, a revised taxonomy with a definition and 2 real examples per class.
3. Proposals, ranked: each with the target (file path for CLAUDE.md / skill / settings, hook event, script, repo
   doc or test), the proposed text or rule, the evidence turns (`path:line` + excerpt), and turns/minutes saved.
4. Heuristics: patterns plain code could label reliably, with the rule.
5. Open questions for the user.

## Constraints

- Read-only. Do not edit code, CLAUDE.md, skills or settings; do not commit. Proposals go in the report only.
- This review session's own turns will appear in the data; skip them.
