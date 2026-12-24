# Four accounts, one playable milestone at a time

Each account gets one comparable assignment per row, eight assignments each. Equal counts are a budget target. They cannot guarantee identical token usage. Keep one task branch open per person. If one task is too large, split it into small PRs with distinct suffixes, record the remainder and move an independent review or fixture to the least busy role by agreement. Do not share accounts.

| Stage | A · Ibrahim | B · Friend 1 | C · Friend 2 | D · Friend 3 |
|---|---|---|---|---|
| 0 · Setup | A0 project and contract | B0 movement | C0 human mannequin | D0 map blockout |
| 1 · Duel | A1 two peers | B1 shoot and shove | C1 poses and cues | D1 score and replay |
| 2 · Party | A2 ten slots | B2 scan and charge | C2 two looks | D2 team and solo sets |
| 3 · Objective | A3 prediction | B3 four more skills | C3 four more looks | D3 Hotspot and settings |
| 4 · Cast | A4 disconnects | B4 final four skills | C4 final four looks | D4 court art and rematch |
| 5 · Tune | A5 host performance | B5 balance | C5 sound and effects | D5 spawns and flow |
| 6 · Release | A6 Windows build | B6 combat regression | C6 asset audit | D6 final interface |
| 7 · Updates | A7 public release feed | B7 launcher and rollback | C7 onboarding and safety check | D7 update UI |

**0 · Foundation.** A0 merges first. B0, C0 and D0 then work in parallel against its small contract. Each standalone preview passes.

**1 · First duel.** Two Windows players on different home networks can connect, shoot, shove, respawn and rematch. Check both views. Fix basic feel before building ten kits.

**2 · Party rules.** Two reference kits work. Test both scoring models in a small group, then validate ten distinct slots and a full-room rejection.

**3 · Objective.** Six kits, a contested Hotspot and readable lagged movement. Run one four-person session.

**4 · Full cast.** Ten unique picks work in all three modes. Check stale effects after respawn, leave and rematch.

**5 · Friend night.** Collect actual 5v5 and FFA feedback. Test the 3060 performance target on representative hardware when available.

**6 · Windows candidate.** One clean Windows install joins, completes a set and rematches. All release blockers resolved or explicitly listed.

**7 · Friends build v1.** An older build notices an approved public release when the channel is enabled. A player with no GitHub account can update, restart and rejoin. Check interruption and safe recovery using [the update plan](docs/08_UPDATES.md).

## Parallel work without merge queues

A0 goes first. Once Ibrahim merges it, B0, C0 and D0 can start together. A can test the A0 shell and prepare the connection fixture while waiting. From stage 1, begin with the previous stage's merged contracts. Each role can work against a local fixture. Merge independent modules before the final wiring when possible. A uses optional adapters and owns one integration check per gate. A6 produces the test build for D6. A retests only release fixes on the final revision.

If a friend requests changes, the author fixes the same PR. If a dependency is missing, name the exact task ID and continue any independent part. Stop at a real dependency. The next chat uses its role handoff, the branch and the PR status. No shared progress file needs four editors.
