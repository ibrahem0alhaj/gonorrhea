# A · Online play & integration
- Current task — A1, two local peers implemented and verified; final gate pending.
- Branch — codex/a1-peers (base 07fe977, B0/C0/D0 merged).
- Changes — core composes Food Court, B pawn and C avatar; debug Host/Join/Leave on UDP 7000.
- Network — ENet host simulates at 60 Hz; 30 Hz sequenced input, reliable numbered action/ack, 20 Hz authoritative snapshots.
- Checks — two independent Godot 4.8 headless processes, `--script res://tests/a/peer_smoke.gd -- --host` and `--client`, passed on 127.0.0.1:17001; final positions matched.
- Checks — foundation smoke passed; two graphical instances connected via Host/Join and each rendered its own mannequin/camera.
- Interface — B0 camera-only update bridged locally; C configure/set_motion invoked when available. B1 action events, C1 cues and D1 host round rules/UI need final routing.
- Blockers — B1, C1, D1 merge and one two-home duel/rematch; A1 remains unchecked. Prediction/interpolation belongs to A3.
- Next — recheck integration on this PR after dependencies merge, coordinate two-home test, then finish A1.
