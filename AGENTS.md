# 10 Unread · development contract

**One chat, one role, one task, one pull request.** Private repo `ibrahem0alhaj/gonorrhea`. Ibrahim reviews and merges. Work on the local PC. Never share accounts.

## Read little

- Use the role from the prompt or branch. Read only `handoffs/<letter>.md`, the relevant row of `tasks/<letter>.md`, `git status -sb` and the files directly affected. Consult one section of a design doc when necessary. The master is for kickoff. Skip full repo scans, recaps, repeated installs and unrelated logs.
- Verify origin, branch and current PR state. For new work fetch main and branch from origin/main as `codex/b0-movement` or equivalent. Continue an existing open PR on its own branch. Preserve unrelated local work. Do not reuse a merged or closed branch. A0 merges before B0/C0/D0. Follow the gates in MILESTONES.md.
- Godot 4.8 Standard, GDScript, Forward+, Windows. A owns shared contracts. Use fixtures where another module is absent. Keep proposals outside your ownership in the handoff.

## Verify the change

Run `git diff --check` and the smallest relevant check. Docs need a focused content check. A shader needs a preview. A gadget needs its own test. A protocol or authority change needs a two-peer smoke test. Reuse prior evidence for unchanged dependencies. Widen only for a specific regression, changed shared interface, or scheduled milestone owned by A. No routine full suite, full import, export or ten-player test per chat.

## Finish automatically

For development changes, keep your handoff under 12 lines with task, branch, changes, check and result, evidence revision or base, blockers and next step. In your own tasks/<letter>.md, tick the current row only after meeting its acceptance checks. Partial tasks stay unchecked. A tick counts toward ROADMAP.md once merged to main. Commit only owned changes. Push only the task branch. Use the GitHub connector or tools/Submit-Change.ps1 to open or update one PR against main. Title it [B1 · Combat] Short change or the matching role. Summarize what this chat did in the PR itself, with the role, task, files, targeted check, result, unverified items and one review step. Preserve the earlier summary on follow-ups. Verify the PR head SHA and URL. Request @ibrahem0alhaj on ready PRs by others. No self-approval, auto-merge, force push or direct main changes. Follow docs/05_PULL_REQUESTS.md for exceptions. Return URL, checks and next action briefly. Never claim an upload that failed. Status and advice requests require no PR or project edits.
