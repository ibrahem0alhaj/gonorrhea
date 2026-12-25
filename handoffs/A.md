# A · Online play & integration
- A21 · Windows v1.9.0 on `codex/a21-windows-release` from `5683a46` after #38 and #39.
- Owner requested both redesigns in a release. Bumped only the updater to build 15. Wire and compatibility ID stay at 13.
- Godot 4.8 exported Windows x64 with embedded data. The EXE booted and both kits fired from its pack in Solo Practice.
- Verified the props, 170 stereo clips and audible output at Fakeeh and Port Said at night.
- Nine updater cases passed on rerun. The first bad-launch test timed out. Four isolated retries restored the original hash.
- Build 14 and 15 clients verified the signed descriptor, byte count and SHA-256.
- EXE SHA-256 `c968fc807d2447a72a995a85e44ad35b9a94e7eecfa76917b55057be4869ee0b`.
- No blockers. Next, publish the tested merge and verify the live upgrade from 14 and current-build response on 15.
