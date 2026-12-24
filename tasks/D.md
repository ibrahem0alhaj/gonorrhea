# D · Friend 3 · Arena, modes & interface

Own game/maps/, game/modes/, game/ui/, source/maps/, source/ui/, game/tests/d/ plus handoffs/D.md and this checklist. Use only your own test folder and source files. A owns global settings and integration. Submit one task at a time. Each task ends with a focused check, short handoff and a verified PR. Match the same-numbered gate in [MILESTONES.md](../MILESTONES.md).

- [x] **D0** (4-8 h) · Sol Low — Build the Food Court arena from primitives with collision, two protected spawn banks, distributed FFA markers and a central zone. Verify routes, cover, camera clearance and ten distinct spawns in an isolated scene.

- [x] **D1** (8-16 h) · Sol Medium — Implement a two-player test round from countdown to KO, respawn, score and replay. Add a simple HUD and connect screen using a fake state fixture. Keep networking in A. Test a second round with cleared state.

- [x] **D2** (10-18 h) · Sol Medium — Implement Receipts and Left on Read, including caps, draws and a three-round scoreboard. Build a ten-slot lobby, ready state and selection UI with locked-pick feedback. Test all 2–10 player counts, odd-team confirmation, scoring and simultaneous final KOs.

- [x] **D3** (8-16 h) · Sol Medium — Implement Hotspot with visible boundary, contested timer and accessible markers. Add settings for captions, independent volume controls, reduced shake and sensitivity. Verify a contested zone and a mixed-direction subtitle.

- [x] **D4** (9-18 h) · Sol Low — Replace arena blocks with a modular cel-shaded food court while preserving tested collision. Add end cards and one-click rematch. Verify routes, spawn exposure, light cost and readability at 720p.

- [x] **D5** (5-10 h) · Sol Low — Fix the demonstrated spawn-flow issue and verify it with the automated arena smoke. Ibrahim deferred human mode, score, spawn and timing validation. Replay modifiers are outside the revised scope.

- [ ] **D6** (4-8 h) · Luna Low — Verify all navigation paths including a lost host and a rematch. Provide the final controls card, English UI review, navigation checklist, and Arabic caption screenshots on the exported candidate.

- [ ] **D7** (6-12 h) · Sol Medium — Wire Check for updates and Update & Restart to the launcher. Handle version mismatch, offline status, progress, cancel, retry and return to lobby. Validate old and new builds with A and B. See docs/08_UPDATES.md.

For a later task use a fresh branch such as `codex/d1-rounds`. If the prior PR is still open, respond to feedback there before starting dependent work.
