# D · Arena, modes & interface
- D5 technical scope complete on `codex/d5-spawn-flow`, base `8afb913`. Ibrahim deferred human validation. No replay modifier in scope.
- A allocates marker children in order. The old modeled shortest exit split was 4 north / 1 south per full bank, with the first four slots all routed north.
- Alternated marker order and moved Start4 1.25 m south in each bank. The modeled split is now 3/2, with every prefix balanced within one. Modeled Hotspot arrival is 4.36–5.61 s at base speed.
- Automated evidence at `f61a2d5`: Godot 4.8 Food Court smoke went from eight prefix failures to zero. All 22 starts, 25 blocked cross-team spawn sightlines, both routes from every team start and 72 camera poses passed.
- Human next step: use `source/maps/D5_PLAYTEST.md` to record the three modes and a swapped-side 5v5 exit/Hotspot run. Body blocking, sightlines under fire, scoring and observed timings remain pending.
