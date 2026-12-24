# A · Online play & integration
- Task — A3 prediction/presentation implemented on codex/a3-prediction from d34ab5e; stage integration pending.
- Cause — A2 presented the 60 Hz pawn and camera transforms directly in solo and host play.
- Changes — interpolated render camera with current mouse aim, client input replay, buffered remote visuals, compact reliable cues. Host keeps movement, damage and skills authoritative.
- Evidence — Godot 4.8 prediction_smoke on UDP 17331/17332 passed at 65–75 ms one-way relay delay. Solo camera advanced between physics ticks at 144 Hz; movement/dash/shove/charge converged with one charge hit.
- Regression — A2 three-peer integrated party smoke passed. Charge test starts from a fresh spawn, after separately verifying one shove displacement.
- B follow-up — B pawn leaves shove_active at ~4.86e-17 after a 3 m shove; Meshari's cast sees >0 and rejects it indefinitely. Repro: shove right on open floor, wait until stationary, then press E. B owns the epsilon fix.
- Pending — B3/C3/D3 integration, four-person Hotspot/human feel, WAN and loss testing. A3 unchecked. Shot rewind was not added.
- Next — review this draft, then finish Stage 3 after the role merges and repeat the focused playtest.
