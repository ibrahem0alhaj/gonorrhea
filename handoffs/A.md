# A · Online play & integration
- Task — A6 Windows x64 private candidate built on codex/a6-windows. Build source c7d4fc3 from main 2b2eb51.
- Delivery — local/stage6/exchange/candidate.zip. READY.txt records its SHA256 and launch steps.
- Package — release EXE and PCK, D6 controls, README with revision, Godot license and third-party notices. Export excludes game tests.
- Template — official Godot 4.8 Standard release archive verified against GitHub's asset SHA256.
- Checks — extracted EXE launched with Forward+ and exited cleanly. Matching Godot loaded the extracted PCK and passed scripted ENet host/join, set result and Play again on loopback.
- Pending — D6 clean Windows release test; A6 stays unchecked. Human/WAN play and RTX 3060 performance remain unverified. A5's 1.6 s sample gap is unresolved.
- Next — D6 verifies the exact hash and tests the packaged EXE on a clean install. No binary commit or publication.
