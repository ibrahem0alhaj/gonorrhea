# A · Online play & integration
- A17 · `codex/a17-game-audio` from `c0b19f3`. Rebuilt the entire game audio bank with OpenAI Sound.
- Added 170 stereo WAVs, including 13 new Arabic readings and 17 loops. Retired the previous 91 files.
- Integrated preloads, per-channel volume, movement and hit variation, bounded voices, map transitions and the Controls & Audio layout fix.
- [Trigger audit](../docs/AUDIO.md) and [mix checks](../source/cast/movement-audio.md) cover the recorded results.
- Godot 4.8 passed bank and burst, menu and slider, mix, movement, duel, prediction and Hotspot checks. Tested the slider at three window sizes.
- Both delayed hero fixtures passed with `-- --steady-observer`. Default ENet intermittently throttled the direct observer on the base and this branch.
- Local 21.4 s Forward+ gameplay recording measured −22.0 LUFS and −5.6 dBTP. No release export or WAN party test.
- No audio blockers. Ibrahim reviews the two Arabic voices, the mix and the slider in Solo Practice before merge.
