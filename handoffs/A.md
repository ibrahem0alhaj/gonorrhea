# A · Online play & integration
- Task — A4 session lifecycle implemented on codex/a4-sessions from ea42e26. Production B4/D4 integration pending.
- Changes — reconnect to the last host, host-exit notice, and capacity-checked late join reservations without pawns or input authority.
- Round boundary — queued peers enter a fresh ready lobby after the round result. Active departures also reopen the lobby and clear round-owned entities, cues and prediction.
- Check — Godot 4.8 session_smoke on UDP 17434 passed queue cancellation, admission, disconnect with an Area3D hazard fixture, rejoin, clean rematch and host exit.
- Regression — A3 delayed prediction smoke passed on UDP 17435/17436. Solo camera advanced within physics ticks 21 times at 144 Hz.
- Pending — connect B4 real hazards and final four kit events, verify D4 end cards/rematch, then tick A4. C paused; use existing visuals and readable cues. Human Hotspot and WAN remain deferred.
- Next — review the draft and replace the hazard fixture with the merged production hazard for the focused disconnect/rematch check.
