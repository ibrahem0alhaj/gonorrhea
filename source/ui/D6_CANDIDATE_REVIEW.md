# D6 Windows candidate review

Candidate `c7d4fc3d861b1f676512ab3c90e630ee5a9cd917`
ZIP SHA256 `14f1884de9568db5d28acf3c36a4fcd4bd18bef57ea05667ac8f3cf022be992e`

| Check | Result |
|---|---|
| ZIP and packaged files | SHA256 matched READY.txt. Fresh extraction contained the EXE, PCK, controls, README and engine notices. |
| Packaged EXE | Launched on the existing Windows PC, rendered via Forward+ on RTX 4080 and exited with code 0. |
| Join, score, result and Play again | Both roles passed the corrected A6 pair procedure on UDP 17551. Matching Godot 4.8 Standard loaded the production PCK. The fixture placed pawns and shortened clocks. ENet carried both KOs and scores, the completed set, and the rematch. Fresh countdown, score, history, HP and ammo were verified. |
| Navigation and English UI | A rendered exported PCK client on UDP 7000 passed Host/Join, missing address feedback, lobby and ready, live start, Escape pointer release, host loss, Reconnect and Leave. The 1280 × 720 settings, lobby, match and connection messages were reviewed. |
| Settings | Open, Done, saved sensitivity and reduced shake, independent Music/Effects/Voice levels, and caption toggle passed. The fixture used a local settings file. |
| Arabic caption | Visually verified joined Arabic shaping in a mixed Arabic/English sample at 1280 × 720. The fixture invoked the production shell API during live play. The candidate has no gameplay caller for that API. |

The pair runner is `exchange/Test-CandidatePair.ps1`. D6's local proof is under `local/d6-pair/` and `local/d6-ui/`, including `arabic-caption.png`, `settings.png`, `lost-host.png`, and `export-ui.gd`. Both runs used the unchanged production PCK.

The release EXE multiplayer UI and a clean Windows installation remain unverified. Queue exit was reviewed in source and awaits a candidate run. Human and WAN testing remain deferred. The controls card now describes what Escape and contested scoring do. This ZIP contains the earlier wording.
