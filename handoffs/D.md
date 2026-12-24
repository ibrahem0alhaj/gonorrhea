# D · Arena, modes & interface
- Task D1 complete on `codex/d1-rounds`, based on `81ecf55`. D0 merged in PR #4.
- `res://modes/round_rules.gd` runs the host-side test round from Lobby through SetEnd and accepts one batch of validated KO events per tick.
- `res://ui/shell.tscn` renders English Host/Join and HUD views and emits player intents.
- Run `res://tests/d/rounds_preview.tscn` (F6). Host or Join locally, use the KO buttons, then Rematch. The fixture ends at 2 KOs or 45 seconds.
- Godot 4.8 `rounds_smoke.gd` passed with zero failures, including a second round with clean scores, clocks, KO attribution and fresh pawn states. Forward+ preview rendered 180 frames cleanly.
- Unverified: live A/B integration and the two-home duel. No D1 fixture blockers.
- Next: Ibrahim reviews the fixture. A wires validated B events and shell intents for the stage 1 duel; D2 follows the gate.
