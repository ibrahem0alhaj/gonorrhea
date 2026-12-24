# A · Online play & integration
- A7 · codex/a7-in-game-update from ba8d0ca. Revised Stage 7 runs in one PR.
- Delivered Desktop/10 Unread.exe, build 1, embedded game data. Controls and engine notices are in Desktop/10 Unread Support.
- One menu Update button checks the fixed stable GitHub feed, verifies the signed descriptor and EXE, shows byte progress and restarts after a safe swap.
- Owner key stays in Windows CNG. Private preparation and checks are in docs/08_UPDATES.md.
- Godot 4.8 Windows export and Desktop Forward+ launch passed. EXE SHA-256 241c4c257f92286cf80c6dfc02103b6df5fe6d64cf737c1202e06774442177dc.
- Test-WindowsUpdate.ps1 passed 9 local cases including restart, settings, tamper, interrupted transfer and failed-launch recovery.
- Instrumented export showed the private-feed message and restored Host. Roadmap checks and git diff --check passed.
- Pending · live public release delivery. The repository stays private. Next · Ibrahim reviews the PR and tests Update on the Desktop copy.
