#!/usr/bin/env python3
import json
import re
import subprocess
import sys
from pathlib import Path

MAIN_OK = Path(__file__).resolve().with_name("main-ok.txt")
CD = re.compile(r"\s*cd\s+(\S+)\s*&&")
GIT_C = re.compile(r"\bgit\s+-C\s+(\S+)")
COMMIT = re.compile(r"\bgit\b[^|;&\n]*\bcommit\b")
POLL = re.compile(r"\b(for|while|until)\b[\s\S]*\bsleep\s+\d")
SEARCH = re.compile(r"(?:^|[|;&(\n]|\bxargs|\bthen|\bdo)\s*(find|grep|egrep|fgrep)\b")
CODE = {
    "//": {
        ".go",
        ".ts",
        ".tsx",
        ".js",
        ".jsx",
        ".mjs",
        ".swift",
        ".rs",
        ".java",
        ".kt",
        ".c",
        ".cc",
        ".cpp",
        ".h",
    },
    "#": {".py", ".sh", ".bash", ".zsh", ".rb"},
}
DIRECTIVE = re.compile(
    r"^(//go:|//nolint|// ?eslint-|// ?@ts-|// ?swiftlint|#!|# ?noqa|# ?type:|# ?nosec|# ?pyright|# ?shellcheck|# ?ruff)"
)


def git(cwd, *args):
    p = subprocess.run(["git", "-C", str(cwd), *args], capture_output=True, text=True, check=False)
    return p.stdout.strip() if p.returncode == 0 else ""


def commit_dir(command, cwd):
    where = Path(cwd)
    if m := CD.match(command):
        where = where / Path(m.group(1)).expanduser()
    if m := GIT_C.search(command):
        where = where / Path(m.group(1)).expanduser()
    return where


def main_ok(repo):
    common = git(repo, "rev-parse", "--path-format=absolute", "--git-common-dir")
    if not git(repo, "remote"):
        return True
    listed = MAIN_OK.read_text().split() if MAIN_OK.exists() else []
    return common in listed


def pre_bash(tool_input, cwd):
    command = tool_input.get("command", "")
    if COMMIT.search(command):
        repo = commit_dir(command, cwd)
        if git(repo, "branch", "--show-current") in ("main", "master") and not main_ok(repo):
            return "Don't commit on main. Start a fresh worktree off an up-to-date main and commit there."
    if POLL.search(command) and not tool_input.get("run_in_background"):
        return "Don't poll in the foreground. Run the wait with run_in_background or Monitor and return to the user."
    if m := SEARCH.search(command):
        tool = "fd" if m.group(1) == "find" else "rg"
        return f"Use {tool} instead of {m.group(1)}."
    return None


def added_lines(path):
    root = git(path.parent, "rev-parse", "--show-toplevel")
    if not root:
        return []
    if not git(root, "ls-files", str(path)):
        return path.read_text(errors="replace").splitlines() if path.exists() else []
    diff = git(root, "diff", "-U0", "HEAD", "--", str(path))
    return [line[1:] for line in diff.splitlines() if line.startswith("+") and not line.startswith("+++")]


def comments(path):
    marker = next((m for m, exts in CODE.items() if path.suffix in exts), None)
    if not marker:
        return []
    return [
        line.strip()
        for line in added_lines(path)
        if (line.strip().startswith(marker) or line.strip().startswith("/*")) and not DIRECTIVE.match(line.strip())
    ]


def main():
    event = json.load(sys.stdin)
    tool, tool_input, cwd = (
        event.get("tool_name"),
        event.get("tool_input") or {},
        event.get("cwd") or ".",
    )
    if sys.argv[1] == "pre" and tool == "Bash" and (reason := pre_bash(tool_input, cwd)):
        decision = {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }
        print(json.dumps({"hookSpecificOutput": decision}))
    elif sys.argv[1] == "post" and tool in ("Edit", "Write", "MultiEdit") and tool_input.get("file_path"):
        path = Path(tool_input["file_path"])
        if found := comments(path):
            shown = "\n".join(found[:5])
            print(
                json.dumps(
                    {
                        "decision": "block",
                        "reason": f"Remove the code comments you added to {path}:\n{shown}",
                    }
                )
            )


if __name__ == "__main__":
    main()
