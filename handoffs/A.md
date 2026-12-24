# A · Online play & integration
- Task — A3 complete based on scripted verification on codex/a3-prediction, PR #16. Merged main through 55825d1 including B3, D3 and the reviewed shove fix.
- Presentation — 60 Hz simulation with render interpolation/current mouse aim, bounded owner replay and buffered remotes. Compact reliable skill cues.
- Integration — Hotspot samples host zone overlap and replicates hold/contest/score. B3 support states use existing mannequins, team tints and visible cues; D3 sensitivity, reduced shake, captions and Effects routing work locally.
- Checks — Godot 4.8 hotspot_party_smoke passed with four scripted ENet peers on UDP 17333. Checked scoring, contested clock, round reset, support actions and settings.
- Delayed check — 130–150 ms simulated RTT passed on UDP 17331/17332, including charge after shove with #17. Solo camera had 22 updates within a physics tick at 144 Hz. A2 party regression passed.
- Deferred by Ibrahim — four-person human Hotspot play and movement feel remain unverified. WAN testing is still deferred. C3 is paused.
- Next — review PR #16. When human playtesting resumes, host with three joiners, pick support kits, contest and then clear the zone, use E and verify both HUDs and cues; try mouse sensitivity and reduced shake.
