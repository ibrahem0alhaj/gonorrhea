# D19 · Compact HUD and rendering clarity
- Branch `codex/d19-hud-clarity` from `c2a0ba1` after #43. Windows v1.11.1, build 18. Wire 13 and `unread-street-17` unchanged.
- [Omer](../source/ui/clarity_omer.jpg) uses red and [Ibrahim](../source/ui/clarity_ibrahim.jpg) uses blue. Each of the ten kits has its own accent.
- Faded portraits, gray passive icons, bar-only health and ammo, one charge line per key and a smaller reload ring on the right.
- Hold Tab for a compact translucent scoreboard. Round results still appear automatically.
- 4× MSAA, sharper signage, smoother ink boundaries and spatial upscaling for reduced fullscreen resolutions. Lighting is unchanged.
- Godot 4.8 menu and match UI tests passed. Inspected Forward+ at 720p and 1080p, both characters, both arenas and ten simulated scoreboard rows.
- Windows menu receipt, both packed practice runs, logo mip levels and signed file verification with clients 17 and 18 passed.
- EXE SHA-256 `b3ddbfb7b90b61d72b9a5cb78ecf52c8ce948f6d93acc6084f1fb4b63c90b1df`.
- No blockers. Low-end GPU performance and a live ten-player match remain untested. Next, publish the approved release and verify the public update from build 17.
