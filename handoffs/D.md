# D · Arena, modes & interface
- Task — D0 complete, branch `codex/d0-courtyard`, base `ef44019` (A0/B0/C0 merged).
- Map — `res://maps/food_court.tscn`: 48 × 36 m blockout, world collision, 5+5 screened team starts, 12 FFA starts and 4 m Hotspot Area3D.
- Preview — `res://tests/d/food_court_preview.tscn` (F6); V toggles walkthrough, R cycles spawns, WASD/mouse/Space/Shift/Q move and test shoulders.
- Check — Godot 4.8 headless `res://tests/d/food_court_smoke.gd`: zero failures for 22 safe starts, 25 blocked cross-team sightlines, 20 team routes (3 m width), 12 FFA routes, solid cover, 72 camera poses, camera recovery and zone overlap.
- Forward+ preview — RTX 4080, 180 frames rendered, exit 0 with no logged errors or warnings.
- Unverified — human route timing and play feel, network integration and ten-player performance. No D0 blockers.
- Next — Ibrahim reviews D0 and A integrates the scene; D1 starts after the stage 0 gate.
