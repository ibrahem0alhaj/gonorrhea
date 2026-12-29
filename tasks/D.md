# D · Friend 3 · Arena, modes & interface

Own game/maps/, game/modes/, game/ui/, source/maps/, source/ui/, game/tests/d/ plus handoffs/D.md and this checklist. Use only your own test folder and source files. A owns global settings and integration. Submit one task at a time. Each task ends with a focused check, short handoff and a verified PR. Match the same-numbered gate in [MILESTONES.md](../MILESTONES.md).

- [x] **D0** (4-8 h) · Sol Low — Build the Food Court arena from primitives with collision, two protected spawn banks, distributed FFA markers and a central zone. Verify routes, cover, camera clearance and ten distinct spawns in an isolated scene.

- [x] **D1** (8-16 h) · Sol Medium — Implement a two-player test round from countdown to KO, respawn, score and replay. Add a simple HUD and connect screen using a fake state fixture. Keep networking in A. Test a second round with cleared state.

- [x] **D2** (10-18 h) · Sol Medium — Implement Receipts and Left on Read, including caps, draws and a three-round scoreboard. Build a ten-slot lobby, ready state and selection UI with locked-pick feedback. Test all 2–10 player counts, odd-team confirmation, scoring and simultaneous final KOs.

- [x] **D3** (8-16 h) · Sol Medium — Implement Hotspot with visible boundary, contested timer and accessible markers. Add settings for captions, independent volume controls, reduced shake and sensitivity. Verify a contested zone and a mixed-direction subtitle.

- [x] **D4** (9-18 h) · Sol Low — Replace arena blocks with a modular cel-shaded food court while preserving tested collision. Add end cards and one-click rematch. Verify routes, spawn exposure, light cost and readability at 720p.

- [x] **D5** (5-10 h) · Sol Low — Fix the demonstrated spawn-flow issue and verify it with the automated arena smoke. Ibrahim deferred human mode, score, spawn and timing validation. Replay modifiers are outside the revised scope.

- [ ] **D6** (4-8 h) · Luna Low — Verify all navigation paths including a lost host and a rematch. Provide the final controls card, English UI review, navigation checklist, and Arabic caption screenshots on the exported candidate.

Stage 7 is consolidated under [A7](A.md).

- [x] **D9** · Replace the arena with Port Noor. Refine the street details, fix overlapping trim, open twelve ground floors and animate the sky and bay. Check lanes, interior routes, elevation, spawns, a two-peer match and the Windows release candidate.

- [x] **D10** · Build the Port Said lobby, character selection, compact HUD, Tab scoreboard and Windows display controls. Fix the ramps and dock cover, add the tuk-tuk and Arabic signs. Check host and guest readiness, damage totals, local input, settings recovery, map sightlines and the Windows export.

- [x] **D15** · Add Fakeeh (فقيه), an indoor Jeddah arena with day and night, bilingual signs and its own surfaces. Give the host a synchronized map choice, remove ramp arrows and update lighting on both maps. Check movement, spawns, capture, two peers, Forward+ and the signed Windows candidate.

- [x] **D16** · Fix Fakeeh door flicker, desk seating and monitor direction, bilingual sign clearance, map-specific lettering and lift depth. Check both lighting modes, map switching, spawn routes, two peers and the signed Windows candidate.

- [x] **D17** · Give both arenas and their lobby images the Street Ink style. Keep collision, gameplay routes and lighting features. Check day and night, movement, the lobby and the signed Windows build with both characters.

- [x] **D18** · Rename the game to Unread, remake the menus, lineup, HUD and sights, widen Omer’s sauce trail, extend his bucket reach and reload on empty. Check the new flow, combat, multiplayer and signed Windows build.

- [x] **D19** · Sharpen characters and lettering, compact the HUD, add personal colors and make the live scoreboard hold-only. Check both heroes, charge and reload displays, Tab input and the signed Windows update.

- [x] **D20** · Render the Ready lineup sharply, simplify character and match selection, put View Kit under each player and wrap reload progress around the right of the sight. Check resizing, kit return, multiplayer layouts, reload behavior and the signed Windows build.

- [x] **D21** · Measure and optimize arena setup, rendering and short-lived effects. Preserve lighting and collision, compare host and client workloads and verify the signed Windows update. [Results](../source/maps/D21_PERFORMANCE.md)

For a later task use a fresh branch such as `codex/d1-rounds`. If the prior PR is still open, respond to feedback there before starting dependent work.
