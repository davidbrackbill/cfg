#!/usr/bin/env python3
import argparse
import json
import os
import re
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path

PROJECTS = Path.home() / ".claude" / "projects"
OUT = Path.home() / ".claude" / "handoffs"
PROMPTS = 6
PROMPT_MAX = 500
SAID_MAX = 3000
SUMMARY_MAX = 4000
HANDOFF_FILE = re.compile(r"""(?<![^\s"'`(])[~/][\w./-]*/handoff[\w./-]*\.md""")


def transcript(sid):
    found = sorted(PROJECTS.glob(f"*/{sid}.jsonl"))
    if not found:
        sys.exit(f"no transcript for session {sid} under {PROJECTS}")
    return found[0]


def texts(content):
    if isinstance(content, str):
        return [content]
    if isinstance(content, list):
        return [b["text"] for b in content if isinstance(b, dict) and isinstance(b.get("text"), str)]
    return []


def human(entry, content):
    if entry.get("isMeta") or entry.get("isSidechain") or entry.get("isCompactSummary"):
        return None
    if isinstance(content, list) and any(isinstance(b, dict) and b.get("type") == "tool_result" for b in content):
        return None
    text = " ".join(texts(content)).strip()
    if not text or text.startswith("[Request interrupted"):
        return None
    if text.startswith("<") and not text.startswith("<pasted_content"):
        return None
    return text


def read_session(path):
    s = {"model": None, "cwd": None, "branch": None, "title": None, "summary": None, "said": None, "todos": None}
    prompts = []
    reads = []
    last_parent = None
    reply_id, reply = None, []
    with path.open("rb") as fh:
        for raw in fh:
            if raw.startswith((b'{"type":"api-request', b'{"type":"file-history', b'{"type":"queue-operation')):
                continue
            try:
                e = json.loads(raw)
            except ValueError:
                continue
            kind = e.get("type")
            if kind == "ai-title" and not s["title"]:
                s["title"] = e.get("aiTitle")
            elif kind == "custom-title":
                s["title"] = e.get("customTitle") or s["title"]
            if kind not in ("user", "assistant") or e.get("isSidechain"):
                continue
            s["cwd"] = e.get("cwd") or s["cwd"]
            if e.get("gitBranch") and e["gitBranch"] != "HEAD":
                s["branch"] = e["gitBranch"]
            message = e.get("message") or {}
            content = message.get("content")
            if kind == "user":
                if e.get("isCompactSummary"):
                    s["summary"] = " ".join(texts(content)).strip()[:SUMMARY_MAX]
                elif text := human(e, content):
                    parent = e.get("parentUuid")
                    if prompts and parent is not None and parent == last_parent:
                        prompts.pop()
                    prompts.append((e.get("timestamp", ""), text[:PROMPT_MAX]))
                    last_parent = parent
                continue
            last_parent = None
            if message.get("model") and not str(message["model"]).startswith("<"):
                s["model"] = message["model"]
            for b in content if isinstance(content, list) else []:
                if not isinstance(b, dict):
                    continue
                if b.get("type") == "text" and b.get("text", "").strip():
                    if message.get("id") != reply_id:
                        reply_id, reply = message.get("id"), []
                    reply.append(b["text"].strip())
                    if message.get("stop_reason") == "end_turn":
                        s["said"] = "\n\n".join(reply)[-SAID_MAX:]
                elif b.get("type") == "tool_use" and b.get("name") == "TodoWrite":
                    s["todos"] = (b.get("input") or {}).get("todos")
                elif b.get("type") == "tool_use":
                    tool_input = b.get("input") or {}
                    found = (
                        [tool_input["file_path"]]
                        if b.get("name") == "Read" and str(tool_input.get("file_path")).endswith(".md")
                        else []
                    )
                    found += HANDOFF_FILE.findall(str(tool_input.get("command", "")))
                    found = [
                        os.path.expanduser(f)
                        for f in found
                        if Path(f).name.startswith("handoff") or Path(f).parent.name == "handoffs"
                    ]
                    reads += [f for f in dict.fromkeys(found) if f not in reads]
    s["prompts"] = prompts[-PROMPTS:]
    s["reads"] = reads
    return s


def run(*cmd, cwd=None):
    try:
        p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=30)
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return p.stdout.strip() if p.returncode == 0 else ""


def git_state(cwd):
    if not cwd or not run("git", "rev-parse", "--is-inside-work-tree", cwd=cwd):
        return None
    lines = [
        f"- worktree: `{run('git', 'rev-parse', '--show-toplevel', cwd=cwd)}`",
        f"- branch: `{run('git', 'branch', '--show-current', cwd=cwd) or 'detached'}`",
        f"- uncommitted files: {len(run('git', 'status', '--porcelain', cwd=cwd).splitlines())}",
    ]
    if ahead := run("git", "rev-list", "--left-right", "--count", "@{upstream}...HEAD", cwd=cwd):
        behind, ahead_n = ahead.split()
        lines.append(f"- vs upstream: {ahead_n} ahead, {behind} behind")
    else:
        lines.append("- no upstream (not pushed)")
    if log := run("git", "log", "--oneline", "-5", cwd=cwd):
        lines.append("- recent commits:\n" + "\n".join(f"  - {c}" for c in log.splitlines()))
    if pr := run("gh", "pr", "view", "--json", "number,url,state,isDraft", cwd=cwd):
        p = json.loads(pr)
        lines.append(f"- PR: {p['url']} ({'draft' if p.get('isDraft') else p.get('state', '').lower()})")
    return "\n".join(lines)


def context(sid, path, s, topic, next_step):
    parts = [
        f"# Handoff context: {topic}",
        "",
        f"Generated {datetime.now().astimezone():%Y-%m-%d %H:%M %Z} from session `{sid}` ({s['title'] or 'untitled'}).",
        f"Transcript: `{path}`.",
        "Everything below is extracted from the transcript and git; read the transcript for anything missing.",
    ]
    if next_step:
        parts += ["", "## Next step (from the outgoing agent)", "", next_step]
    if git := git_state(s["cwd"]):
        parts += ["", "## Git state", "", git]
    if s["todos"]:
        parts += ["", "## Todo list", ""] + [f"- [{t.get('status', '?')}] {t.get('content', '')}" for t in s["todos"]]
    if s["reads"]:
        parts += ["", "## Handoff files this session read", ""] + [f"- `{f}`" for f in s["reads"]]
    if s["summary"]:
        parts += ["", "## Latest compaction summary", "", s["summary"]]
    if s["prompts"]:
        parts += ["", "## My recent prompts, oldest first", ""] + [f"- {ts[:16]} {t}" for ts, t in s["prompts"]]
    if s["said"]:
        parts += ["", "## The outgoing agent's last message", "", s["said"]]
    return "\n".join(parts) + "\n"


def herdr(*args):
    p = subprocess.run(["herdr", *args], capture_output=True, text=True)
    try:
        return json.loads(p.stdout or "{}")
    except ValueError:
        return {}


def wait_status(pane, wanted, timeout):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        status = (herdr("pane", "get", pane).get("result") or {}).get("pane", {}).get("agent_status")
        if status in wanted:
            return status
        time.sleep(1)
    return None


def main():
    ap = argparse.ArgumentParser(description="Hand this Claude session's work to a new agent in a herdr tab.")
    ap.add_argument("topic")
    ap.add_argument("--model", help="defaults to the model this session is running")
    ap.add_argument("--next", dest="next_step", help="one line on what the worker should do next")
    ap.add_argument("--session", default=os.environ.get("CLAUDE_CODE_SESSION_ID"))
    ap.add_argument("--cwd", help="defaults to the session's last working directory")
    ap.add_argument("--dry-run", action="store_true", help="write the context file and print the prompt only")
    a = ap.parse_args()
    if not a.session:
        sys.exit("no session id: pass --session or run inside Claude Code")
    path = transcript(a.session)
    s = read_session(path)
    model = a.model or s["model"] or "claude-opus-5-5"
    cwd = a.cwd or s["cwd"] or os.getcwd()
    OUT.mkdir(parents=True, exist_ok=True)
    ctx = OUT / f"{a.session}.md"
    ctx.write_text(context(a.session, path, s, a.topic, a.next_step))
    prompt = (
        f'<agent-prompt from="{a.session}" via="handoff"/> You are continuing the "{a.topic}" work from Claude '
        f"session {a.session}. Read {ctx} in full, then read the end of the transcript it names for anything it "
        "doesn't cover. Confirm in a few lines what state the work is in and what you will do next, then carry on."
    )
    result = {"model": model, "cwd": cwd, "context": str(ctx), "transcript": str(path), "prompt": prompt}
    if a.dry_run:
        print(json.dumps(result, indent=2))
        return
    if os.environ.get("HERDR_ENV") != "1":
        result["run_yourself"] = f"cd {cwd} && claude --model {model}"
        print(json.dumps(result, indent=2))
        return
    tab = herdr(
        "tab", "create", "--workspace", os.environ["HERDR_WORKSPACE_ID"], "--cwd", cwd, "--label", a.topic, "--no-focus"
    )
    pane = tab["result"]["root_pane"]["pane_id"]
    result |= {"tab": tab["result"]["tab"]["tab_id"], "pane": pane}
    herdr("pane", "run", pane, f"claude --model {model}")
    if not wait_status(pane, {"idle", "done"}, 60):
        sys.exit(json.dumps(result | {"error": "worker never reached idle"}, indent=2))
    herdr("agent", "prompt", pane, prompt)
    if not wait_status(pane, {"working"}, 10):
        herdr("agent", "send-keys", pane, "Enter")
    result["started"] = wait_status(pane, {"working"}, 20) == "working"
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
