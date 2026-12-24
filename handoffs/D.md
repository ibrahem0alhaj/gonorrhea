# D · Arena, modes & interface
- D2 complete on `codex/d2-party`, based on `fbde704`.
- Rules add configured Receipts and Left on Read, final-tick scoring, repicks, three-round history, sudden death, side changes and rematch. The unconfigured A1 duel retains its original limits.
- Lobby adds ten stable seats, unique picks, Ready, team swaps, explicit odd confirmation and unanimous extra-seat rotation. The shell renders snapshots and emits intents.
- Preview: F6 `res://tests/d/party_preview.tscn`, set room size and mode, fill picks, start, then use fixture KO and clock controls. One seat opens untimed practice.
- Godot 4.8 `party_smoke.gd` and D1 `rounds_smoke.gd` passed. A1 host/client loopback regression passed on UDP 17242. Forward+ preview rendered 180 frames cleanly.
- Unverified: live party lobby and mode synchronization, human LAN/internet play. The fixture leaves the Food Court map and battle code intact.
- Next: A wires `party_lobby.gd` intents/snapshots and `round_rules.gd.configure()` into the party session; D3 starts after the Stage 2 gate.
