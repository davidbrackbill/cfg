#!/usr/bin/env bash
# Runs inside the "new" overlay pane (real pty, so fzf/read work).
# Fuzzy-pick a repo (bare-repo/worktree layout, same convention as ~/db/bin/wt),
# prompt for a branch name, then open it as a worktree workspace.
set -uo pipefail

die() { printf '\033[0;31mERROR:\033[0m %s\n' "$*" >&2; read -r -p "Press enter to close..." _; exit 1; }

CONFIG_FILE="$HERDR_PLUGIN_CONFIG_DIR/config.toml"
[[ -f "$CONFIG_FILE" ]] || CONFIG_FILE="$HERDR_PLUGIN_ROOT/config.toml"
[[ -f "$CONFIG_FILE" ]] || die "No config.toml found (looked in config dir and plugin root)"

CONFIG_JSON=$(yq -p toml -o json "$CONFIG_FILE") || die "Failed to parse $CONFIG_FILE"
REPOS_DIR=$(echo "$CONFIG_JSON" | jq -r '.repos_dir')
BRANCH_PREFIX=$(echo "$CONFIG_JSON" | jq -r '.branch_prefix // ""')
REPOS_DIR="${REPOS_DIR/#\~/$HOME}"

[[ -d "$REPOS_DIR" ]] || die "repos_dir not found: $REPOS_DIR"

repo_list=()
for dir in "$REPOS_DIR"/*/; do
  [[ -d "$dir" ]] || continue
  name="$(basename "$dir")"
  [[ -d "$dir/${name}.git" ]] && repo_list+=("$name")
done
[[ ${#repo_list[@]} -gt 0 ]] || die "No bare repos found under $REPOS_DIR"

repo="$(printf '%s\n' "${repo_list[@]}" | fzf --prompt="repo > " --height=40% --header='Pick a repo, ESC to cancel')"
[[ -n "$repo" ]] || exit 0

printf 'Branch name: '
read -r branch
branch="${branch#/}"
[[ -n "$branch" ]] || die "Branch name required"

git_branch="${BRANCH_PREFIX}${branch}"
bare="$REPOS_DIR/$repo/${repo}.git"
worktree_path="$REPOS_DIR/$repo/$branch"

# The bare repo's own HEAD can be a dangling symbolic ref (e.g. left pointing
# at a branch that was since deleted), so don't rely on it as the create base.
default_branch="$(git -C "$bare" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)"
default_branch="${default_branch#origin/}"
[[ -n "$default_branch" ]] || default_branch="main"

base_ref="$default_branch"
git -C "$bare" show-ref --verify --quiet "refs/heads/$default_branch" || base_ref="origin/$default_branch"

if [[ -d "$worktree_path" ]]; then
  "$HERDR_BIN_PATH" workspace create --cwd "$worktree_path" --label "$branch" --focus \
    || die "Failed to open existing worktree at $worktree_path"
elif git -C "$bare" show-ref --verify --quiet "refs/heads/$git_branch"; then
  "$HERDR_BIN_PATH" worktree create --cwd "$bare" --branch "$git_branch" --path "$worktree_path" --label "$repo" --focus \
    || die "worktree create failed (branch: $git_branch, path: $worktree_path)"
else
  "$HERDR_BIN_PATH" worktree create --cwd "$bare" --branch "$git_branch" --base "$base_ref" --path "$worktree_path" --label "$repo" --focus \
    || die "worktree create failed (branch: $git_branch, base: $base_ref, path: $worktree_path)"
fi

# `worktree create --cwd <bare>` also opens a workspace for the bare dir
# itself as a side effect; closing that one cascades and kills the linked
# worktree workspace too, so leave it and just re-focus our actual target.
target_id="$("$HERDR_BIN_PATH" workspace list | jq -r --arg p "$worktree_path" '.result.workspaces[] | select(.worktree.checkout_path == $p) | .workspace_id')"
[[ -n "$target_id" ]] && "$HERDR_BIN_PATH" workspace focus "$target_id" >/dev/null 2>&1

"$HERDR_BIN_PATH" pane close "$HERDR_PANE_ID" >/dev/null 2>&1 || true
