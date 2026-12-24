# C · Cartoon cast, effects & sound
- C1 complete on codex/c1-poses from main e91b7f9. C0 rig and GLB are reused.
- Avatar accepts configure, set_motion and play_event. Team 0 is orange and team 1 is cyan.
- In-place idle, run, fire, melee and hit clips use the common skeleton. Airborne uses a tuck pose.
- Impact burst, dash streaks and shield hoops also render muted. Three Sound effects downmixed to mono.
- A routes approved fire/melee/dash to the source, hit to the target and shield to its wearer. Hit position is world-space.
- Godot 4.8 C1 duel smoke passed 20 checks. C0 rig smoke and Forward+ muted preview passed.
- Run res://tests/c/duel_preview.tscn. Space toggles run, 1–5 trigger actions and cues, M toggles mute.
- Audio decode and levels checked. In-game mix and live two-peer routing await integration.
- No C1 blocker. Next is milestone 1 integration and review, then C2 reference skins after the gate.
