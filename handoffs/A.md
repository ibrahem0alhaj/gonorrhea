# A · Online play & integration
- Task — A6 Windows x64 private candidate built on codex/a6-windows. Build source c7d4fc3 from main 2b2eb51.
- Delivery — local/stage6/exchange/candidate.zip. READY.txt records its SHA256 and launch steps.
- Package — release EXE and PCK, D6 controls, README with revision, Godot license and third-party notices. Export excludes game tests.
- Template — official Godot 4.8 Standard release archive verified against GitHub's asset SHA256.
- Checks — extracted EXE launched with Forward+ and exited cleanly. Two distinct Godot 4.8 processes loaded the exact candidate PCK on UDP 17551 and both passed admission, two scored rounds, set result and Play again with a clean reset.
- Pending — D6 clean Windows release test; A6 stays unchecked. Human/WAN play and RTX 3060 performance remain unverified. A5's 1.6 s sample gap is unresolved.
- Next — D6 can run exchange/Test-CandidatePair.ps1 and review PAIR-RESULTS.txt. The old host-only fixture entered practice before the joiner existed. Two-process PCK smoke and standalone EXE launch are separate evidence.
