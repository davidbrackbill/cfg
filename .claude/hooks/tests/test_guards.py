import importlib.util
import subprocess
from pathlib import Path

spec = importlib.util.spec_from_file_location("guards", Path(__file__).parents[1] / "guards.py")
guards = importlib.util.module_from_spec(spec)
spec.loader.exec_module(guards)


def repo(tmp_path, branch, remote=True):
    subprocess.run(["git", "init", "-q", "-b", branch, str(tmp_path)], check=True)
    if remote:
        subprocess.run(
            ["git", "-C", str(tmp_path), "remote", "add", "origin", "git@x:y.git"],
            check=True,
        )
    return tmp_path


def test_commit_on_main_is_denied_unless_local_only(tmp_path):
    assert "main" in guards.pre_bash({"command": "git commit -m x"}, repo(tmp_path / "a", "main"))
    assert guards.pre_bash({"command": "git commit -m x"}, repo(tmp_path / "b", "feature")) is None
    assert guards.pre_bash({"command": "git commit -m x"}, repo(tmp_path / "c", "main", remote=False)) is None
    repo(tmp_path / "d", "main")
    assert "main" in guards.pre_bash({"command": f"cd {tmp_path} && git -C d commit -qam x"}, tmp_path / "b")


def test_poll_loops_and_search_tools():
    loop = "for i in $(seq 1 30); do gh pr checks; sleep 15; done"
    assert "background" in guards.pre_bash({"command": loop}, ".")
    assert guards.pre_bash({"command": loop, "run_in_background": True}, ".") is None
    assert guards.pre_bash({"command": "find . -name x"}, ".") == "Use fd instead of find."
    assert guards.pre_bash({"command": "ls | grep x"}, ".") == "Use rg instead of grep."
    assert guards.pre_bash({"command": "git grep x; rg find; fd grep"}, ".") is None


def test_added_comments_are_flagged(tmp_path):
    repo(tmp_path, "feature")
    (tmp_path / "a.go").write_text("package a\n// explains\n//go:generate x\n")
    (tmp_path / "a.py").write_text("#!/usr/bin/env python3\nx = 1  # trailing ok\n# explains\n# noqa: E501\n")
    (tmp_path / "a.md").write_text("# heading\n")
    assert guards.comments(tmp_path / "a.go") == ["// explains"]
    assert guards.comments(tmp_path / "a.py") == ["# explains"]
    assert guards.comments(tmp_path / "a.md") == []
    subprocess.run(["git", "-C", str(tmp_path), "add", "."], check=True)
    subprocess.run(
        [
            "git",
            "-C",
            str(tmp_path),
            "-c",
            "user.email=a@b",
            "-c",
            "user.name=a",
            "commit",
            "-qm",
            "x",
        ],
        check=True,
    )
    (tmp_path / "a.go").write_text("package a\n// explains\n//go:generate x\nfunc F() {}\n// new one\n")
    assert guards.comments(tmp_path / "a.go") == ["// new one"]
