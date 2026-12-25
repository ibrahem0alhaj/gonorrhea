# B · Friend 1 · Movement, combat & balance

Own game/combat/, game/tests/b/ plus handoffs/B.md and this checklist. Use only your own test folder and source files. A owns global settings and integration. Submit one task at a time. Each task ends with a focused check, short handoff and a verified PR. Match the same-numbered gate in [MILESTONES.md](../MILESTONES.md).

- [x] **B0** (4-8 h) · Sol Medium — Create a standalone capsule test arena using A0 input names. Implement camera-relative movement, jump, dash, mouse look, shoulder swap and camera collision. Test diagonal speed, one wall and a dash into cover. Expose a reusable pawn with no network calls.

- [x] **B1** (9-16 h) · Sol Medium — Implement the shared foam blaster, magazine, reload, health, melee sweep and capped knockback as host-driven rules. Supply a stationary target fixture. Verify five hits, one shove, a wall and a duplicate input.

- [x] **B2** (6-12 h) · Sol Medium — Implement Ibrahim and Meshari using a shared kit data format. Test scan visibility and a single swept charge hit. These are the two reference kits for information and physics.

- [x] **B3** (8-16 h) · Sol Low — Add Akeel, Omar, Muath and Weezly as data plus small handlers. Test shield expiry, interrupted meals, FFA self-heal and one boosted kick per cast.

- [x] **B4** (10-18 h) · Sol Medium — Add Bajunaid, Adham, Osama and Abdulaziz. Test occlusion, nonstacking slow, blink clearance and the warning pulse. Do not create a second physics system.

- [x] **B5** (6-12 h) · Sol Low — Automated scope complete. Validate the balance analyzer on synthetic rows split by build, mode, kit and pilot. Human playtesting, selection of a demonstrated outlier, tuning and before/after replay are deferred. Gameplay stats are unchanged.

- [ ] **B6** (4-8 h) · Sol Low — Polish aim and hit feedback timing with C. Run targeted regression for the changed actions plus one shared combo. Report remaining balance uncertainty.

Stage 7 is consolidated under [A7](A.md).

- [x] **B11** · Build shared walking, running, sprinting, jumping and sliding for Port Said. Check the standard, light and heavy profiles, low cover, both ramp directions, guest prediction and a signed Windows build. Keep all ten kits on standard for now.

- [x] **B12** · Build Ibrahim’s light movement, keyboard beam, Blink, team Ping, Full Bars and router EMP. Add the original hero model, portrait, Syrian Arabic lines, lobby kit viewer and practice target. Check the kit under delay with an ally and an enemy, then verify a signed Windows build.

- [x] **B13** · Rework movement and Ibrahim’s weapon sounds, add footsteps on stone and wood, and tune the beam to 50 cells and 6.75 damage per hit. Check reload timing, movement, remote playback under delay and a signed Windows build.

- [x] **B14** · Build Omer’s heavy kit, team healing, sauce trails, bucket finisher and Open Buffet. Retune Ibrahim, footsteps and cooldowns. Revise aiming, bar-only health, icons, kit selection and host-selected night lighting for Port Said. Check both heroes with delayed peers, the rendered HUD and a signed Windows build.

- [x] **B14 follow-up** · Restore audible footsteps, replace jumps, slides and dashes, overhaul the effects mix and add personal footstep volume. Check stereo output, distance, cover, mutes, both heroes under delay and the signed Windows build.

For a later task use a fresh branch such as `codex/b1-combat`. If the prior PR is still open, respond to feedback there before starting dependent work.
