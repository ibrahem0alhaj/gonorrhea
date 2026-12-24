# B · Movement, combat & balance
- Task — B1 complete on codex/b1-combat, base 07fe977. B0 is merged.
- Changes — host foam blaster, aim, magazine/reload, HP/KO, melee sweep and collision-aware shove.
- Preview — F6 on res://tests/b/combat_preview.tscn for a stationary capsule target and local combat HUD.
- Checks — Godot 4.8 combat smoke passed five-hit KO, duplicate input, reload, 3.000 m shove, world cover and wall clearance.
- Authority — loopback ENet peers connected; guest combat entry rejected and host shot applied. B0 movement smoke and Forward+ preview passed.
- A integration — register each host pawn by its PawnState slot, pass validated numbered combat presses to submit_actions, then step rules after pawn movement.
- A integration — route AIM in InputFrame.held and shoulder presses to the host pawn, replicate PawnState and route action_event GameEvents.
- Unverified — A1 gameplay transport, cross-house play, combat feel and round/score integration. No local B1 blocker.
- Next — review B1 in the standalone scene, then wire the first duel through A and D.
