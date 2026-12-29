# D21 · Arena and menu performance
- Branch `codex/d21-arena-performance` from `ae3a95e` after #45. Windows v1.11.3, build 20. Wire 13 and `unread-street-17` unchanged.
- Skip hidden world rendering, split scenery for camera and shadow culling, index flat faces, transform packed arrays and redraw the sight independently.
- Reuse Omer’s local visual effects with per-player limits. No authority, collision, lighting or graphics-quality changes.
- [Godot 4.8 results](../source/maps/D21_PERFORMANCE.md) include both maps, day and night, menu, Ready, ability effects, memory, occlusion and UV trials.
- Map, pooled effect and match UI tests passed. Expanded face positions and collision signatures matched v1.11.2. Two rendered local peers and delayed Omer test passed.
- Both packed kits, practice firing, menu receipt and update signature checks on clients 19 and 20 passed.
- EXE SHA-256 `368a6f04080827a6aa4d0d5e754de483f40c280c1f07019ca1312e2163650e91`.
- No blockers. Follow up on atrium 1% lows and slower GPUs. Internet play and enemy AI loads unmeasured. Next, publish and check the public update from build 19.
