# D · Arena, modes & interface
- D3 complete on `codex/d3-hotspot`, base `d34ab5e`.
- Hotspot uses the existing 4 m zone, one point per uncontested second, a 35-point cap, 120 s rounds and team set rules. The ring, world label and HUD show occupancy and elapsed contested time in text.
- A configures `hotspot` and passes validated current zone occupant slot IDs as the fourth argument to `rules.advance()` each host tick. Publish `hotspot_mask` and `hotspot_contested_seconds` for HUD and `Hotspot.set_objective_state()`.
- A reads `shell.settings.sensitivity` for both axes of local mouse input and `reduced_shake` for local camera effects. B/C can read the reduced-shake flag before adding local camera impulses. Route audio to Music, Effects and Voice; A/C can call `shell.show_caption(text, duration)`.
- Preview F6 `res://tests/d/party_preview.tscn`. Select Hotspot, fill picks, start, and choose zone occupancy. Settings and Preview bilingual caption exercise the local UI.
- Godot 4.8 Hotspot smoke and D2 regression passed. Forward+ mixed Arabic/English render inspected. A1 loopback duel passed on both peers on UDP 17343.
- Unverified: live Hotspot replication, four-person play, game camera settings and existing audio emitter routing. Next: A integrates the host zone sample and the local preferences.
