# At the end of a development chat

**Target only [ibrahem0alhaj/gonorrhea](https://github.com/ibrahem0alhaj/gonorrhea) → main.** The initial plan was authorized directly on main. Future changes go through review. This is a finish step performed by the active chat with repo access. Nothing watches chats in the background. Publishing a public game build is a separate owner decision. The submission helper intentionally requires a private development repo. A chat closed before submission must resume on its own branch.

## Identify each chat inside its PR

Use titles like `[A1 · Online] Connect two players`, `[B1 · Combat] Add melee knockback`, `[C1 · Cast] Add a hit reaction` and `[D1 · Arena] Show the round score`. The branch and task ID identify the workspace even when an author name is uninformative.

Fill the [PR template](../.github/PULL_REQUEST_TEMPLATE.md) in plain English. Lead with exactly what this chat changed. Include the touched areas, the focused test and real result, remaining uncertainty, and one action Ibrahim can try. Include a compact note for each later chat that changes the same PR. Preserve older notes and any human edits. A chat response alone is insufficient. Avoid unnecessary mentions or long logs.

## Normal path

1. Verify that this is the intended private repo. Use the task branch, for example `codex/b0-movement`. Confirm the authenticated identity belongs to that builder. Keep any unrelated work untouched. Initial setup needs Git push access and a GitHub connector with repo and PR write access, or [GitHub CLI](https://cli.github.com/) authenticated by the builder.
2. Do the specific checks for the task and inspect only the relevant diff. Record results, branch, files and next step in the role handoff. Mark the task row `[x]` in its own list only when complete. Leave blocked tasks unchecked. The progress calculator reads main.
3. Stage only named files, inspect the staged diff, run `git diff --cached --check`, and commit. Push the current task branch normally. Never force-push, commit credentials, upload raw private recordings, publish a release or push directly to main. A text question or unchanged checkout needs no PR.
4. Use the connected GitHub tools to find an existing PR for this exact repo, author, head and base. Update it on the next push. If none exists, open one with the template. Recheck after a timeout before retrying. Never reuse closed or merged branches. Preserve human review notes and keep the PR summary current.
5. For a ready PR by a friend request review from **@ibrahem0alhaj** once. For a PR authored by Ibrahim, do not request his own review. If formal approval is required, another collaborator reviews it. Ibrahim decides when to merge. [GitHub review rules](https://docs.github.com/en/pull-requests/how-tos/review-pull-requests/reviewing-proposed-changes-in-a-pull-request)
6. Verify the returned PR is open in the right repo, targets main, and has the pushed branch and local HEAD SHA. Return the link and any check that remains unverified. Attach the PR in Codex if supported. Never enable automatic merge or approve on the owner's behalf.

## If something goes wrong

- **Failing test** · Fix the cause first. If meaningful work is genuinely blocked, open a draft when supported, otherwise a clearly marked `[BLOCKED]` PR. Name the exact missing evidence. Keep it off the merge list. For a previously ready PR, mark the blocker on the existing PR, never make a duplicate.
- **No access** · Keep the local commit, state exactly what succeeded and what needs access, then resume on the same branch. Never ask for a token in chat. If push succeeded and creation failed, retry just the missing PR step.
- **Conflict** · Reconcile only the owned files or coordinate with the owner. Recheck the specific interface. Prefer one editor per scene and one owner per binary. Never resolve a binary conflict by deleting another person's source.
- **Regression after merge** · Keep the last playable ZIP locally. Identify the offending change and propose a focused revert PR. Preserve main history.
- **Large files** · Keep the first assets small. Choose [Git LFS](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-git-large-file-storage) and check storage limits before tracking large binary sources. Do not put builds in Git.

## Optional CLI fallback for the coding chat

If the GitHub connector is unavailable, use the included PowerShell helper after a scoped local commit and successful checks. It performs the push itself. Prepare a reviewed UTF-8 report from the PR template in ignored `local/pr.md`. Do not include private data. Keep the headings `## What I did`, `## Checks`, `## Risks` and `## Review`. For an update include the previous summary and the new changes. The following command is for a completed B0 on branch `codex/b0-movement` from the clone root.

```powershell
.\tools\Submit-Change.ps1 -Task B0 -Title 'Add shoulder camera and movement' -BodyFile .\local\pr.md -Checks Passed
```

Use real values. The helper is pinned to this private repo, its original numeric ID, the role branch format and main. It checks a clean tree and refuses an empty diff or ambiguous PR. It can manage a draft with `-Checks Blocked` where available. Inspect an existing description for human edits before replacing its managed section. Use the connector for manually edited reports and other exceptions. A verified URL is the success signal. [GitHub CLI create](https://cli.github.com/manual/gh_pr_create) · [Edit](https://cli.github.com/manual/gh_pr_edit)
