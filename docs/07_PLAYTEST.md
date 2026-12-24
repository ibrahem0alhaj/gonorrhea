# Proving one thing at a time

## Minimum checks per change

| Change | Check | Widen only when |
|---|---|---|
| Prompt, copy or plan | Review the changed passage and its links or numbers. | It changes an actual game rule or an interface. |
| Single ability | Trigger once, try the named counter and one boundary. | The shared damage, physics or timer code changed. |
| Model or shader | Preview one pose from playing distance and check team readability. | A common rig, material or budget changed. |
| Sound or captions | Play the cue once and check its muted fallback. | The mixer, font or caption system changed. |
| Arena or scoring | Run the affected route or a short scripted score sequence. | A shared spawn, rule or round reset changed. |
| Network | Two local peers run the exact scenario. Record host and client outcome. | Timing, connection or authority changed. Add one remote peer when justified. |
| Release | A coordinates one group pass against a named build. | A specific fix invalidates a result. |

Save the command, result, environment and evidence revision in the PR. Read earlier evidence first. Never record a planned playtest as passed. A headless check cannot validate a rendered look, a human joke or actual home internet timing.

## One two-home duel

1. Host and join from two networks. Check the same version and distinct player ownership.
2. Each player alternates moving, shoulder swapping, shooting near cover, reloading and shoving the other into a wall. Confirm no phantom hits, input lock, duplicated shove or repeated snapping.
3. Verify a KO scores exactly once, respawn shield drops on attack, a second round starts cleanly and one rematch works.
4. Drop one client, then the host. Confirm both paths recover and no permanent ghost occupies a slot. Log actual round-trip time. Compare smoothness on host and client.

## Balance with ten friends

D2 checks each room size from 2 to 10 using fixtures, verifies 1-player practice and the 11th rejection, and checks both teams stay nonempty and at most five. Play one odd-sized round with volunteers. Keep uneven and modified rounds out of the normal balance sample.

Start with a calibration round using equal gear and no skills. Then try a full Receipts set, a Left on Read set and Hotspot. Rotate characters between players and swap team sides. For FFA use a different starting pick each round. Let everyone choose freely in a final rematch. Keep any experimental modifiers off for baseline comparisons.

Use anonymous slot IDs when recording results. Log build, mode, round, pick, pilot, side, ping, KOs, deaths, effective heals or shields, knockback distance, point seconds, fun score 1–5 and the worst moment. Use this header for a local playtest note.

```text
build | mode | round | slot | kit | side | ping | KO/D | utility | zone s | fun | note
```

If all ten picks occur in every team round, one player's skill can dominate a kit's apparent win rate. Rotate each kit through multiple pilots. Compare repeat matches on opposite sides. Treat a 45–55% team win band or about 10% first places in ten-player FFA as rough long-run reference points, never as guarantees or reasons to rebalance after one evening. Look for an outlier across three or more pilots and multiple nights. Check whether it lacks a readable counter. Adjust one number by a small step and replay the failing matchup. Preserve separate team and solo evidence.

## Performance and private releases

- Target Windows x64 at 1920×1080, medium settings, 60 fps on an RTX 3060-class PC under ten-player load. Warm the map, then measure a busy 60 s exchange with all skills. Save median and 95th percentile frame time, spikes, net traffic and host tick cost. Use 16.7 ms as the 60 fps frame budget. Report exact CPU, GPU, driver, settings and build with the result.
- Four RTX 4080 development PCs do not establish 3060 performance. Get a volunteer on representative hardware. If none is available, label that target unverified. Try stable 120 fps on the development machines as a stretch goal.
- Before a group build, verify ten distinct characters, both sides, FFA, contested zone, three rounds, rematch, missing player and host exit. Check startup on a clean Windows PC and the muted Arabic subtitle path. Confirm every player can quit. Do not run this whole list on routine tasks.
- Keep the last good ZIP and a versioned change note. For a bad session the group can all return to the same prior build. Ask each player which moment they want again, which one felt unfair and which line to retire. One fix and one idea go into the next discussion.
