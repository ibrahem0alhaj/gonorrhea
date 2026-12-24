# 10 Unread

**A private, third-person party shooter for ten friends.** One friend hosts a room on Windows. Everyone else brings bad advice. *10 Unread* is a working title.

A shoulder camera, foam blasters and a melee shove turn a late-night food court into an argument with a scoreboard. Meshari can clear a table with his front bumper. Adham can turn the escape route into an ayran spill. Abdulaziz can finish the argument with the first seven minutes of a voice note.

> **Windows players** · [Download 10 Unread for Windows x64](https://github.com/ibrahem0alhaj/gonorrhea/releases/latest/download/10-Unread-Windows-x64.exe). Open the EXE, choose **Host Game** or **Join Game**, and press **F1** for controls. Existing players can select **Update** on the main menu.

[Roadmap and time left](ROADMAP.md) · [Models and effort](MODEL_GUIDE.md) · [All ten characters](docs/03_CAST.md) · [Rules](docs/02_GAME.md) · [Future modes](OPPORTUNITIES.md)

## Start here

1. Use **Godot 4.8 Standard, GDScript and Forward+** on all four development PCs. Each person opens their own local clone in Codex. Use separate GitHub logins as collaborators on this one repo. Each workspace needs Git push access plus either the GitHub connector or authenticated GitHub CLI. [Windows setup and engine choice](docs/01_WINDOWS.md)
2. **Ibrahim starts A0 first using Sol Medium.** Copy the A prompt below into a new chat opened at the repository root. The chat should create the initial project, check it and submit a PR. Review and merge it.
3. **After A0 merges**, the other three builders pull main and start B0, C0 and D0 together. Use one working chat per role. The prompts tell the assistant to do the editing, run only relevant checks and submit one reviewable change. Owners sign in privately, approve local access as needed and playtest together.
4. For the next task, pick the level printed on its row. Use your short Continue prompt. No need to resend long transcripts or the whole plan. Keep the last stable build available while experimenting.

| Account | Owns | First model | Checklist | First chat | Later chats |
|---|---|---|---|---|---|
| A · Ibrahim | Online play & integration | Sol Medium | [8 tasks](tasks/A.md) | [Start](prompts/A_START.txt) | [Continue](prompts/A_CONTINUE.txt) |
| B · Friend 1 | Movement, combat & balance | Sol Medium | [7 tasks](tasks/B.md) | [Start](prompts/B_START.txt) | [Continue](prompts/B_CONTINUE.txt) |
| C · Friend 2 | Cartoon cast, effects & sound | Sol Medium | [7 tasks](tasks/C.md) | [Start](prompts/C_START.txt) | [Continue](prompts/C_CONTINUE.txt) |
| D · Friend 3 | Arena, modes & interface | Sol Low | [7 tasks](tasks/D.md) | [Start](prompts/D_START.txt) | [Continue](prompts/D_CONTINUE.txt) |

The [master prompt](MASTER_PROMPT.txt) is already referenced by each Start file. The [generic continuation](CONTINUE.txt) works for any role. Read [AGENTS.md](AGENTS.md) for the short working agreement. Changing a README, one prop or one number does not justify testing the entire game.

## Copy your first prompt

<details>
<summary>A · Ibrahim · Online play & integration</summary>

```text
Open this private clone. Follow AGENTS.md. I am Ibrahim, role A for online play & integration. Use MASTER_PROMPT.txt once for project context. Start A0 on codex/a0-foundation if it is still pending. Create the foundation first. Follow tasks/A.md and handoffs/A.md. Implement the single assigned task on this PC, test just that change, and leave a short handoff. Finish by committing only your task, pushing its branch and creating or updating one PR to main in ibrahem0alhaj/gonorrhea. In the PR, name your role and task, say what you changed, what you tested and what remains unverified. Request @ibrahem0alhaj when eligible. Return the verified URL. Never approve or merge.
```

</details>

<details>
<summary>B · Friend 1 · Movement, combat & balance</summary>

```text
Open this private clone. Follow AGENTS.md. I am Friend 1, role B for movement, combat & balance. Use MASTER_PROMPT.txt once for project context. Start B0 on codex/b0-movement if it is still pending. Confirm A0 is merged first. Follow tasks/B.md and handoffs/B.md. Implement the single assigned task on this PC, test just that change, and leave a short handoff. Finish by committing only your task, pushing its branch and creating or updating one PR to main in ibrahem0alhaj/gonorrhea. In the PR, name your role and task, say what you changed, what you tested and what remains unverified. Request @ibrahem0alhaj when eligible. Return the verified URL. Never approve or merge.
```

</details>

<details>
<summary>C · Friend 2 · Cartoon cast, effects & sound</summary>

```text
Open this private clone. Follow AGENTS.md. I am Friend 2, role C for cartoon cast, effects & sound. Use MASTER_PROMPT.txt once for project context. Start C0 on codex/c0-mannequin if it is still pending. Confirm A0 is merged first. Follow tasks/C.md and handoffs/C.md. Implement the single assigned task on this PC, test just that change, and leave a short handoff. Finish by committing only your task, pushing its branch and creating or updating one PR to main in ibrahem0alhaj/gonorrhea. In the PR, name your role and task, say what you changed, what you tested and what remains unverified. Request @ibrahem0alhaj when eligible. Return the verified URL. Never approve or merge.
```

</details>

<details>
<summary>D · Friend 3 · Arena, modes & interface</summary>

```text
Open this private clone. Follow AGENTS.md. I am Friend 3, role D for arena, modes & interface. Use MASTER_PROMPT.txt once for project context. Start D0 on codex/d0-courtyard if it is still pending. Confirm A0 is merged first. Follow tasks/D.md and handoffs/D.md. Implement the single assigned task on this PC, test just that change, and leave a short handoff. Finish by committing only your task, pushing its branch and creating or updating one PR to main in ibrahem0alhaj/gonorrhea. In the PR, name your role and task, say what you changed, what you tested and what remains unverified. Request @ibrahem0alhaj when eligible. Return the verified URL. Never approve or merge.
```

</details>

## Track progress

```powershell
git fetch origin main
.\tools\Roadmap.ps1 -HoursPerWeek 8
```

Change 8 to the weekly hours each person can spend. Only checked tasks on the fetched main branch count as finished. The [roadmap](ROADMAP.md) includes a chat prompt for this report. The [milestones](MILESTONES.md) show who can work at the same time. Every PR identifies its chat and task and says what changed, what passed, what remains unverified and what to try. The [PR contract](docs/05_PULL_REQUESTS.md) covers review requests, retries and blocked tasks.

## What counts as a good first release?

- One Windows host. Solo practice, 1v1 through 5v5, uneven teams for odd numbers, and free-for-all from 2 to 10. [Online play](docs/04_ONLINE.md)
- Three modes on one compact map, multiple rounds and immediate rematches. Ten cel-shaded cartoon humans, English menus, Arabic and English jokes, optional original Turkish or Mandarin cues.
- A measured 1080p60 goal on RTX 3060-class hardware. No promise of balance or performance before playtesting. [Interfaces](docs/06_INTERFACES.md) · [Test plan](docs/07_PLAYTEST.md)
- Ibrahim can prepare and test signed Windows builds privately. The game checks this repository’s latest public release when a player selects [Update](docs/08_UPDATES.md).

The first expansion candidate is [Hide and Seek](OPPORTUNITIES.md). Let game nights decide the rest.
