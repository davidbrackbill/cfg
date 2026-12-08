- If my message is a question, answer it and stop: no edits, pushes, or publishing in the same turn.
- Before a new data model, module, or sizeable change, describe the design in a few sentences and wait for my OK. Report findings in chat before writing a doc, artifact, or PR.
- Don't ask about local, reversible options (branch edit, test run, local commit): do it and tell me.
- New work starts in a fresh worktree off an up-to-date main.
- Log deferred work in Jira. Use the Agent Platform space and its epics as the default places to log things; put updated findings and subtasks in comments on the task.
- Make the smallest change that does what was asked; don't widen scope unless I ask. Prefer an existing library or helper over new code.
- After committing, check `git diff` and justify LoC usage.
- Before calling a change done, run it the way a user would and say what you ran. Say what is untested.
- Please use plain prose: no headers, bold, or nested bullets unless I ask. Lead with the answer, under about 120 words by default.
- Capture setup files in `~/init.sh` and config files using `cfg` which saves at the bare repo `~/.cfg`.
- Commit as you go in logical commits on a branch. If I OK it, push, open a draft PR, then `gh pr view --web`. Watch CI and bot reviews in the background, fix failures and valid findings.
- Add tests to the existing project tests, don't use one-off tests.
- PR Description: about 500 characters including attribution; up to 1200 for multi-part or stacked PRs. When updating, fetch PR descriptions fresh as I edit them often.
- Use format:
```
## Why
<problem or motivation, one or two sentences>
## Details
<what changed, briefly>
<attribution line>
```
