# A · Online play & integration
- Current task — A0, foundation complete; awaiting review.
- Branch — codex/a0-foundation.
- Changes — Godot 4.8 Forward+ project, 14 input actions, collidable test floor, camera and light.
- Shared API — GameContract, InputFrame, PawnState and GameEvent in game/shared/.
- Checks — headless `--editor --import` and `--script res://tests/a/foundation_smoke.gd` passed.
- F5 — lit floor displayed on Windows (RTX 4080, Vulkan Forward+), zero warnings/errors; F8 stopped cleanly.
- Evidence — Godot 4.8.stable.official.6b1d9928d; base 8f67677.
- Blockers — none for A0. Networking, gameplay, export and performance are unverified future work.
- Next — Ibrahim reviews/merges A0, then B0/C0/D0 proceed; A1 integrates their previews.
