# B · Movement, combat & balance
- B3 complete on codex/b3-skills from d34ab5e. Host kit data covers Akeel, Omar, Muath and Weezly.
- Godot 4.8 support smoke passed shield absorption/expiry, meal interruption and eight ticks, ally/FFA healing, boosted wall clearance and one 5 m kick per cast.
- B0 movement, B1 combat and B2 signature smoke passed. Boosted physics displacement was steady in the fixture.
- A/C public skill events use value.kit and value.phase. Akeel, Omar and Weezly send cast duration and end reason; Omar sends tick amount.
- Muath sends cast with patient slot in target and actual healing in value.amount. Weezly's kick phase identifies the struck slot.
- A can use PawnState.shield and cooldowns credit_limit/sole_mate for presentation. Existing numbered SKILL input and private scan routing still apply.
- Unverified — production cue playback, rendered movement jitter and network play feel. No local B3 blocker.
- Next — review support_skills_smoke.gd, connect cues, and use A's live view to investigate reported movement jitter.
