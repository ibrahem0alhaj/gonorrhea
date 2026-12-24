# B · Shared movement
- B11 on `codex/b11-movement` follows build 6 at `53304ee` in #29. Windows build 7, v1.4.0.
- WASD runs, Alt walks, Shift sprints, Ctrl slides, Space jumps and C dashes. F1 lists bindings.
- All ten kits use Standard. Light and Heavy are tested profiles in movement_profile.gd, with no assignments yet.
- Slides steer and brake, respond to slope and shrink the body and muzzle height. Jump has ledge grace and input buffering.
- Wire 10 carries action flags and pose. Owners also receive replay timers. Hosts and guests must both update.
- Godot 4.8 passed input, movement, map routes, low cover, shove, skill interactions and rig checks. Verified controls and slide poses in Forward+.
- Packed 60 Hz drills measured a 1.20 m jump and 6.29 m standard flat slide. Delayed ENet guest and host converged after a slide-jump.
- Pinned RSA signature and EXE digest verified. Desktop build reached the main menu. No code blocker. Human tuning, WAN and ten-player movement are unverified.
- Next try turns and a slide-jump down each citadel ramp. Compare the profiles before assigning individual character movement.
