# Which model should I use?

Use **Sol Low** for a normal, well-defined change. Choose **Sol Medium** when the task requires several interacting pieces. Try **Luna Low** for small editing and status requests. Reserve **Astra** for the small number of jobs where multiplayer correctness is most expensive to get wrong.

The model list in this session included GPT-6.3 Astra, GPT-6.2 Sol and GPT-6 Luna. Choose the corresponding family available on each PC. These are suggested starting points, not a measured price comparison. Account availability, limits and usage can vary. The prompts cannot switch the model selector for you. Pick the level in your own local chat. No setting guarantees correct code.

| Task stage | A · Online | B · Combat | C · Cast | D · Arena |
|---|---|---|---|---|
| 0 · Foundation | Sol Medium | Sol Medium | Sol Medium | Sol Low |
| 1 · First duel | Sol Medium | Sol Medium | Sol Medium | Sol Medium |
| 2 · Party rules | Sol Medium | Sol Medium | Sol Low | Sol Medium |
| 3 · Objective | Sol Medium | Sol Low | Luna Medium | Sol Medium |
| 4 · Full cast | Sol Medium | Sol Medium | Sol Low | Sol Low |
| 5 · Friend night | Sol Medium | Sol Low | Luna Medium | Sol Low |
| 6 · Windows candidate | Sol Low | Sol Low | Luna Low | Luna Low |
| 7 · One-click update | Sol Medium | Sol Medium | Sol Low | Sol Medium |

Each task row in [A](tasks/A.md), [B](tasks/B.md), [C](tasks/C.md) and [D](tasks/D.md) also lists its starting level. Choose for the work in front of you. If a C3 session is just swapping known material IDs and props, Luna Medium is enough to try. If a rig breaks, isolate it in the preview and use Sol Medium. For A1 host authority and A3 network prediction, start with Sol Medium. Escalate only a reproducible, isolated problem to Astra Medium. Keep the working branch intact. No planned task starts on Astra. For B7, use an established updater library and get a separate human review of the update verification and rollback boundary. If the team cannot verify it, keep distributing the manual ZIP.

## Spend less per session

| Small follow-up | Start with | Stop when |
|---|---|---|
| Read status, calculate time, fix one typo or update a handoff | Luna Low | One answer or a checked diff. |
| Draft lines, labels, variants from a tested pattern | Luna Medium | The right data row and one preview are checked. |
| Change one rule, cooldown, icon, menu, or existing scene | Sol Low | A focused behavior check passes. |
| New scene contract, physics, match state or nontrivial Blender script | Sol Medium | The new component and its direct boundary work. |
| Reproducible cross-peer bug after a focused attempt | Astra Medium | Two clients agree on the failing case. |
| Hard-to-reproduce movement correction, conflicting timing or data loss risk | Astra High | Root cause, fix and one regression test are documented. |

If a simple attempt fails, isolate one example and read the relevant error before moving up. Stop a loop after two attempts that produce no new evidence. Carry a short failing case into the next setting. For a missing login, tool, file or player, fix the dependency. A stronger model cannot supply it. Avoid XHigh, Max, Ultra or Persistent as the everyday setting here. Drop back down for the following small task.

## Short continuation

The short prompts in prompts/ already point at the role handoff. Open the same repo and use the correct continuation file. Do not paste prior chat transcripts, all ten biographies or entire logs. Save the last working commit or base, exact check, result and one next action in the handoff. For a caught error, quote only the relevant lines.

A status question costs no new game tests. A headset or caption change needs one preview. A single gadget needs one targeted behavior test and relevant edge case. A changed protocol needs two local peers. The team shares the result of a coordinated ten-player check. Repeat it only on a new release milestone or a change that could invalidate the result.

After the first two stages compare real usage and failed retries across the four accounts. Reassign isolated test or content work by agreement if one owner runs out sooner. Do not chase an exact per-account split by generating extra work.
