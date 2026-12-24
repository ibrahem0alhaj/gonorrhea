# A · Online play & integration
- Task — A1 implementation complete and verified locally; Ibrahim deferred the two-home check.
- Branch — codex/a1-peers, existing PR #5; merged main through d78a7de (B1/C1/D1).
- Changes — host-only combat and D1 round rules, replicated C1 cues/animations, HUD, HP/ammo, scores, respawns and rematch.
- Checks — two Forward+ Godot 4.8 instances ran `duel_smoke.gd` as host/client; both passed shots, shove, reload, cue, KO/respawn, score and rematch checks.
- Regression — two-process `peer_smoke.gd` passed with matching positions; integrated foundation smoke passed.
- Trial — use the same PR head on two Windows PCs; open game/project.godot, F5, Host on UDP 7000 and Join the host's public IPv4.
- Deferred check — WAN connection, duel and rematch remain unverified. Existing local evidence is unchanged.
- Next — review PR #5. Run the internet trial when a second network is available, record both views, and fix any issues it reveals.
