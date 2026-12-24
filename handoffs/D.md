# D · Lobby and match interface
- D10 on `codex/d10-lobby-hud`, based on Port Noor `31a2218` from #28. Windows build 5, v1.3.0.
- Added optional room nicknames, ten character picks, three host modes, ready and start controls. Current venue is Port Noor in daylight.
- HUD shows health, shields, ammo, reload, timed effects and cooldowns. Tab shows kills, deaths, damage and round results. Esc opens the match menu.
- Wire 9 carries absolute damage and the melee timer. The host counts only actual shield and health loss. Both peers must update.
- Settings support windowed, exclusive and borderless display, resolution, confirm and timed revert.
- Godot 4.8 passed the UI, party, Hotspot and rematch checks. Two local ENet peers agreed on 36 damage, 1 kill and 1 death using the Windows pack.
- Rendered all three display modes. Keep, revert, timeout and config reload passed. Reviewed sample lobby, HUD and Tab layouts at 720p and 1080p.
- No known blocker. Human ten-player play and WAN conditions remain unverified. Character portraits, individual ability artwork and additional venues are deferred.
- Next review readiness with a guest, inspect Tab after a hit, then switch display modes from Esc.
