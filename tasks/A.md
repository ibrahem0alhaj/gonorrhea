# A · Ibrahim · Online play & integration

Own game/core/, game/net/, game/shared/, game/project.godot, game/export_presets.cfg, game/tests/a/, tools/ plus handoffs/A.md and this checklist. Use only your own test folder and source files. A owns global settings and integration. Submit one task at a time. Each task ends with a focused check, short handoff and a verified PR. Match the same-numbered gate in [MILESTONES.md](../MILESTONES.md).

- [x] **A0** (3-6 h) · Sol Medium — Create the Godot 4.8 Standard Forward+ project under game/. Set the input map, a runnable empty main scene with a test floor and light, and the small shared API from docs/06_INTERFACES.md. No gameplay or other owners’ files. Headless import once, launch and verify a clean F5 with the empty shell.

- [x] **A1** (10-18 h) · Sol Medium — Wire B0, C0 and D0 from core. Implement ENet listen host, join by IP, two owned pawns, sequence validation and authoritative state updates. Provide a debug connection flow and integrate B1/C1/D1. Prove the integrated duel with two local instances.
  - Deferred by Ibrahim — two-home duel and rematch remain unverified. Run the internet playtest when a second network is available and fix any issues it reveals.

- [x] **A2** (8-16 h) · Sol Medium — Support 1–10 slots, solo practice, even and odd team splits, host admission, protocol/build rejection, ready and unique character selection. Route D’s round events and B’s first two skills. Verify two local clients cannot own the same slot and simulate capacity without ten live friends.
  - Production B2/C2/D2 integrated. Both modes passed with a local host and two joining peers; full capacity was simulated.

- [x] **A3** (12-24 h) · Sol Medium — Add local prediction and server reconciliation for movement, remote interpolation, and compact effect events. Check lagged shoves and avoid applying impulses twice. Add bounded shot history only if the two-home test shows a hit problem.
  - B3/D3 integration, scripted four-peer Hotspot and delayed movement passed. Ibrahim deferred the four-person human playtest. Human play remains unverified.

- [x] **A4** (5-10 h) · Sol Medium — Finish reconnect-to-lobby behavior, late join queue, cleanup and host-exit message. Confirm the last four kits replicate via existing messages. Test a disconnect during a hazard and a rematch without stale entities.
  - Production B4/D4 integration and focused ENet checks passed. Human Hotspot, ten-player crowding and WAN remain unverified.

- [x] **A5** (6-12 h) · Sol Medium — Measure host ticks and bytes per peer with ten slots, check loss and latency under a controlled test. Fix the largest observed synchronization issue. Reuse the other owners’ evidence.

- [ ] **A6** (4-8 h) · Sol Low — Produce a candidate Windows x64 ZIP locally with version, support files, credits and controls. Coordinate the single release test. Record the tested revision and remaining blockers. Do not commit or publish binaries.
  - Windows candidate built and smoke-tested locally. D6 clean-Windows release test pending.

- [x] **A7** (6-12 h) · Sol Medium — Deliver the single-file Windows game with one main-menu Update button, signed stable releases, byte progress and automatic restart. Verify local signed upgrades, settings, failed transfers, tampering and launch recovery. Check the private-feed message and Desktop launch. [Owner instructions](../docs/08_UPDATES.md).

- [x] **A17** · Rebuild game audio with OpenAI Sound. [Audit every trigger](../docs/AUDIO.md), replace the bank with preloaded stereo WAVs, mix separate channels with variation and voice limits, and verify the clips, loops, settings and recorded gameplay.

- [x] **A18** · Prepare the approved v1.8.0 Windows build 14, check the exported game and verify the signed update with build 13 and build 14.

- [x] **A21** · Prepare the approved v1.9.0 Windows build 15 for Ibrahim and Omer. Play-check the export, run Windows update recovery tests and verify the signed update with builds 14 and 15.

For a later task use a fresh branch such as `codex/a1-peers`. If the prior PR is still open, respond to feedback there before starting dependent work.
