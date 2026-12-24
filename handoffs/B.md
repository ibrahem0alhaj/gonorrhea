# B · Movement, combat & balance
- B4 complete on codex/b4-final-skills from ea42e26. Host combat runs the four remaining E skills.
- Godot 4.8 final_skills_smoke passed occlusion, nonstacking/dash escape, blink clearance, warning timing, death/disconnect/reset and guest authority on UDP 17444. B0 movement and shove recovery passed.
- Public event kind skill uses value.kit, phase, position and host_tick. Show a visible placeholder for each cast cue, even with audio muted.
- Bajunaid windup (0.25 s) → burst → end. Adham cast (4 s, radius 3.6) → end. Show rattle tell and a white patch outline.
- Osama land (flash; clear interpolation/prediction even on short blinks) and cast (2 s, yaw, departure position) → end. Double is visual only.
- Abdulaziz windup (1.4 s, radius 3.8) → pulse → end. Show a countdown ring and pulse at the fixed position.
- Start/end placeholders by source + kit. End reason is expired/interrupted. Clear all on round/phase or session teardown and clear source visuals on roster removal; unregister_pawn cancels effects on disconnect/reset and KO cancels immediately.
- A4 snapshot note — ayran_slow reduces ordinary running and preserves a short slide; forward the cooldown for local prediction. Transport can reuse existing skill value payload.
- Unverified — live A4 presentation, end-to-end effect timing and play feel. Next — wire visible placeholders and check one live cast of each kit.
