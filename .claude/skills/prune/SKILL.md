---
name: prune
description: Remove git worktrees of this bare repo that are merged, have no changes, closed-unmerged, or stale, and delete local branches whose upstream is gone once their commits are merged. Never forces, never deletes remote branches, and keeps anything with local-only work. Use when asked to prune, clean up, or close worktrees or branches.
argument-hint: "[--dry-run] [--stale-days N (default 60)]"
---

# prune

The logic lives in the `prune` CLI (`~/db/prune`, installed with `uv tool install --editable ~/db/prune`; see its README). Do not reimplement it here.

1. Run `prune -n [--stale-days N]` from the bare repo's parent directory (for example `~/ld/mcp`) or any of its worktrees. Print the plan.
2. If the set is large or the user passed `--dry-run`, stop there.
3. Otherwise run `prune [--stale-days N]` to act. It removes merged, no-changes and clean old trees, prunes stale entries, and deletes gone-upstream branches whose tips are merged.
4. The plan may end with `needs approval` lines: closed-unmerged PR trees and old trees that hold commits no remote has. Ask the user with one multi-select AskUserQuestion (tree, reason, age), then run `prune --approve name1,name2`. Approving a closed tree also deletes its local branch; the tip SHA is printed for restore.
5. Report what was removed, deleted and kept from the output, and the restore commands it printed.

Dirty trees are never removed. Pass `--include-open-prs` only if the user asks.
