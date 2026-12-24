# D · Arena, modes & interface
- D5 technical scope complete on `codex/d5-spawn-flow`, base `8afb913`. Ibrahim deferred human validation. No replay modifier in scope.
- A allocates marker children in order. The old modeled shortest exit split was 4 north / 1 south per full bank, with the first four slots all routed north.
- Alternated marker order and moved Start4 1.25 m south in each bank. The modeled split is now 3/2, with every prefix balanced within one. Modeled Hotspot arrival is 4.36–5.61 s at base speed.
- Automated evidence at `f61a2d5`: Godot 4.8 Food Court smoke went from eight prefix failures to zero. All 22 starts, 25 blocked cross-team spawn sightlines, both routes from every team start and 72 camera poses passed.
- Human next step: use `source/maps/D5_PLAYTEST.md` to record the three modes and a swapped-side 5v5 exit/Hotspot run. Body blocking, sightlines under fire, scoring and observed timings remain pending.

- D6 in progress on `codex/d6-interface`, base `2b2eb51`. Controls card is in `source/ui/controls.md` and copied to the shared Stage 6 exchange.
- Existing A navigation handles lost-host reconnect and queue exit; SET_END opens Play again; Escape returns the pointer/menu. The preview fixture is not export evidence.
- Export verification is pending. `READY.txt` and candidate ZIP were absent at the last check. D6 checklist stays unchecked.
- Once A provides a matching SHA and candidate, extract only into ignored local test output and check launch, English UI, host loss, rematch, leave, caption and settings on that exact ZIP. Save captures locally. Human two-home play remains unverified.