# A · Online play & integration
- Task — A2 complete; final production integration on codex/a2-lobby, merged main through a2b9fea.
- Changes — D2 lobby, team/rotation controls, Receipts/Left on Read scoring, repicks, spawn banks, scoreboard and rematch.
- Skills — B2 numbered host actions, caster-only Ibrahim markers, Meshari windup on all views and one contact; C2 props and Blue/Orange tints match D2.
- Check — Godot 4.8 integrated lobby_smoke on UDP 17123 passed with host plus two ENet clients, both modes, ready/pick ownership, cooldown retention/reset and three-round FFA/rematch.
- Evidence — scripted positioning and shortened clocks; ten slots simulated. Two-process peer/duel regressions and foundation smoke passed.
- C follow-up — C2 visual work is merged and verified in A2, but tasks/C.md still shows C2 unchecked. Ibrahim moved bilingual voices to C5; let C reconcile its checklist.
- Deferred — A1 two-home test and human play feel remain unverified. Bilingual voices are expected silent pending C5.
- Next — review PR #12. For a human check, host with two joiners, pick Ibrahim/Meshari, ready and confirm uneven teams; check scan, charge, score/respawn and rematch in both modes.
