# When can we play?

**Starting estimate, before any game implementation** · 32 work packages across four accounts. 214–420 person-hours total. The first playable target is a short two-home duel. Version 1 aims for ten players, three modes and one-click updates. The project can keep growing after that.

## Check what's actually left

Ask a project chat the following. It needs only four small checklists, with no game launch.

```text
Fetch origin main without changing my branch. Run ./tools/Roadmap.ps1 -HoursPerWeek 8. Report finished and remaining tasks, next playable milestone, biggest dependency and revised range. Do not scan the project, test, change files or create a PR for this status request.
```

Or run in PowerShell from the clone root. Change 8 to the realistic weekly hours **per builder**.

```powershell
git fetch origin main
.\tools\Roadmap.ps1 -HoursPerWeek 8
```

The calculator reads the last fetched origin/main. A task is done only when its role ticks the row in a merged PR. Work in progress still counts at its full estimate. For an extracted offline pack use `-Source WorkingTree` and treat the results as a snapshot. If PowerShell is restricted, read [A](tasks/A.md), [B](tasks/B.md), [C](tasks/C.md) and [D](tasks/D.md) on main. No policy changes needed.

## Baseline schedule

| Stage | What's playable or testable by the end | Added parallel hours | Cumulative weeks at 8 h each |
|---|---|---:|---:|
| 0 | Run the shell. Inspect movement, one rig and map separately. | 9–18 | 1.4–2.8 |
| 1 | **Two players across different homes** can duel, shove, respawn and rematch. | 10–18 | 3.0–5.6 |
| 2 | Team and FFA rules, ten slots, two signature kits and temporary looks for the rest. | 10–18 | 4.5–8.4 |
| 3 | Six kits, Hotspot, controls, captions and smoother remote movement. | 12–24 | 6.4–12.2 |
| 4 | **All ten characters** and the finished first arena for a private group test. | 10–18 | 8.0–15.0 |
| 5 | Playtest results, balance changes and performance evidence. | 7–14 | 9.1–17.2 |
| 6 | Versioned Windows ZIP that runs on a clean PC. Play a full set and start the next. | 8–16 | 10.3–19.7 |
| 7 | **Version 1** with [Update & Restart](docs/08_UPDATES.md) for approved public GitHub Releases, integrity checks and rollback. | 8–16 | 11.6–22.2 |

These are rough planning ranges for beginners using local coding assistants. They include implementation, local review and debugging. They are not measurements of ChatGPT usage. The model takes the longest remaining assignment per parallel stage. A0 precedes the other three setup tasks, and A6 supplies D6's release build. A 25% allowance covers routine rework. Full-group availability, severe networking issues, usage limits or new scope can move the date.

| Hours each per week | First duel | Version 1 |
|---:|---:|---:|
| 5 | 5–9 weeks | 19–36 weeks |
| 8 | 3–6 weeks | 12–23 weeks |
| 12 | 2–4 weeks | 8–15 weeks |

**Workload target** · A 54–106 h, B 55–106 h, C 51–102 h, D 54–106 h. The four owners should compare actual time and remaining account capacity at each milestone. Re-estimate only unfinished rows when the data changes. Keep the checkbox and hour format unchanged. Tick a row when its written acceptance checks pass. Distinguish local checks from human playtests in the PR. A task can be split across PRs. Tick it in the final one only.

See [stage gates](MILESTONES.md) for dependencies, [the playtest](docs/07_PLAYTEST.md) for release checks, and [opportunities](OPPORTUNITIES.md) for what comes after group nights.
