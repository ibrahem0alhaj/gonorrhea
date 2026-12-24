# B · Movement, combat & balance
- Task — B2 complete on codex/b2-abilities, base fbde704. B0/B1 are merged.
- Changes — shared kit data, Task Manager scan, Parking Assist swept charge and capped 5 m push.
- Checks — Godot 4.8 signature smoke passed scan privacy/timing, cooldowns, one charge hit, blocked path and wall clearance.
- Evidence — ephemeral two-peer loopback relay matched the first hit and withheld the host's private markers. B0/B1 smoke regressions passed.
- A2 input — pass validated numbered SKILL presses to CombatRules.submit_actions and step after pawn movement. Preserve the skill cooldown on respawn and reset it on a fresh round.
- A2 privacy — route private_action_event(recipient_slot, event) only to that slot. scan_marker has target, fixed position and value.duration seconds from host_tick. scan_clear removes that caster's markers.
- C2 cues — public action_event kind skill carries value.kit and value.phase. Meshari adds direction, duration on windup/rush, and reason on end. Damage and KO reuse hit/ko events.
- Unverified — production A2 transport, C2 cues and human play feel. No local B2 blocker.
- Next — review signature_smoke.gd, then wire A2 routing and C2 cues against these events.
