# A · Online play & integration
- Task — A2 lobby and admission implemented; production B2/C2/D2 integration pending.
- Branch — codex/a2-lobby, based on origin/main fbde704.
- Changes — host-owned 1–10 slots, unique picks, ready/start, solo practice, Receipts team splits and Left on Read FFA.
- Network — per-peer input ownership, build/wire admission and compact motion frames; roster and match events stay reliable.
- Check — Godot 4.8 lobby_smoke on UDP 17120 passed with two joining clients, a simulated full room, rejection, skill/cue fixtures and slot reuse.
- Regression — foundation smoke and two-process peer/duel smokes on UDP 17121/17122 passed; movement positions matched.
- Integration — connect B2 to skill_requested/route_skill_event, verify C2 configure/cues, and replace A's temporary lobby and party-rules adapter with D2.
- Pending — B2/C2/D2 merges and a small party with both scoring modes; A2 unchecked. A1 two-home check is still deferred.
- Next — update this PR after dependencies merge and repeat the focused party check.
