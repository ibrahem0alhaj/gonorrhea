# B · Movement, combat & balance
- Current task — B0 complete, ready for review.
- Branch — codex/b0-movement, based on merged A0 at 822110c.
- Changes — game/combat/pawn.tscn and pawn.gd expose the capsule, VisualRoot, local camera, step/apply_state/read_state.
- Preview — run res://tests/b/movement_preview.tscn (F6) for WASD, mouse, jump, dash and shoulder swap.
- Checks — Godot 4.8 headless movement_smoke.gd passed, 7.000 m straight/diagonal, 4.000 m dash, 1.204 m jump.
- Collision — wall and dash into cover stopped at expected capsule clearance; camera retraction, restoration and shoulder swap passed.
- Standalone scene — rendered via Vulkan Forward+ on RTX 4080 for 180 frames, exit 0 with no logged errors or warnings.
- Unverified — manual play feel, multiplayer integration and performance; no blockers for B0.
- Next — Ibrahim reviews B0; A can use the pawn contract, and B1 starts after the milestone gate.
