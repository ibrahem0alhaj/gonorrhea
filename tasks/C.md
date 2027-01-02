# C · Friend 2 · Cartoon cast, effects & sound

Own game/cast/, game/fx/, game/audio/, source/cast/, source/audio/, game/tests/c/ plus handoffs/C.md and this checklist. Use only your own test folder and source files. A owns global settings and integration. Submit one task at a time. Each task ends with a focused check, short handoff and a verified PR. Match the same-numbered gate in [MILESTONES.md](../MILESTONES.md).

- [x] **C0** (6-12 h) · Sol Medium — Build one original cel-shaded human mannequin with a reusable skeleton, simple face, two-tone material and hand sockets. Use a repeatable Blender script if available. Export GLB to a standalone preview scene, check scale, silhouette and pose. No production skins yet.

- [x] **C1** (8-16 h) · Sol Medium — Create reusable idle, run, fire, melee and knockback poses. Add short impact, dash and shield cues with visual fallbacks. Verify the same rig on both teams and a muted preview. No combat logic.

- [ ] **C2** (5-10 h) · Sol Low — Finish Ibrahim and Meshari on the common rig with router, steering wheel, toy bumper, charge tell and personal scan effect. Add the first approved bilingual cue pair. Verify tells from a distance.

- [ ] **C3** (9-18 h) · Luna Medium — Build Akeel, Omar, Muath and Weezly with modular props, material variants, melee poses and readable skill cues. Verify all four in the same preview. Use approved original cues or timed silence.

- [ ] **C4** (9-18 h) · Sol Low — Build Bajunaid, Adham, Osama and Abdulaziz. Add the warning ring, splash, decoy and taped burst visuals. Preview with color and sound disabled separately.

- [ ] **C5** (7-14 h) · Luna Medium — Finish the approved voice and SFX bank, mix priorities and subtitles data. Check Arabic and optional Turkish or Mandarin cues with D. Optimize the most expensive character or effect in a ten-figure preview.

- [ ] **C6** (3-6 h) · Luna Low — Check asset credits, import portability, missing dependencies, team visibility and reduced flashes. Fix release issues and provide the small credits manifest to A.

Stage 7 is consolidated under [A7](A.md).

- [x] **C19** · Redesign Ibrahim in Blender. Deliver an editable scene and game meshes, preserve the 20-joint rig and animated equipment, and verify team colors, movement and kit views in Port Said and Fakeeh.

- [x] **C20** · Rebuild Omer and his delivery kit in Blender. Preserve his painted face, rig and abilities. Verify both teams in Port Said and Fakeeh, all nine ammo states, reload and live throws.

- [x] **C21** · Remove both characters’ dialogue and retain gameplay sound effects. Remake Ibrahim and Omer in Blender and match both arenas to Street Ink. Check portraits, team colors, equipment, movement, abilities and day/night lighting in Godot.

- [x] **C22** · Build Weezly in Blender and integrate Heartbreaker, In Stride, High Beam, high-top kick and Love Letter. Verify his menu art, combat, multiplayer effects and Windows build.

- [x] **C23** · Replace Weezly’s gun and kit with sticky pouch combos, hand animation and 13 recorded sound effects. Verify his cast, audio, multiplayer and Windows build.
- [x] **C24** · Build Akeel’s card kit, restore Weezly’s footsteps and add per-life streak medals and recorded cues. Verify combat, UI, audio, four peers and the Windows build.
- [x] **C25** · Build Adham’s rig, skewer kit, copper ayran mug and Closing Time shutters. Verify combat, two peers, UI, audio and the Windows build.

For a later task use a fresh branch such as `codex/c1-poses`. If the prior PR is still open, respond to feedback there before starting dependent work.
