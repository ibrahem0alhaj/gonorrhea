# D · Arena, modes & interface
- D4 complete on `codex/d4-food-court`, base `ea42e26`.
- Food Court uses reusable cel materials, tiled flooring and signed stalls on its existing collision. The shell shows a set result card and sends the existing rematch intent on Play again.
- Godot 4.8 Food Court smoke verified 22 starts, 25 blocked cross-team start sightlines, 20 three-metre team routes, 12 FFA routes and 72 camera poses. D2 party regression passed.
- D4 Forward+ smoke verified 1280×720 arena and result captures and a single-click reset of ten fixture slots. Static RTX 4080 GPU median was 0.082 ms cel vs 0.110 ms lit blocks in the sampled view.
- Five starts fit per bank with 3 m separation. A 3 m tested corridor cannot fit five 0.76 m capsules abreast. Test simultaneous departures and Hotspot convergence; if queues persist, distribute spawn preferences across exits before widening the map.
- Live ten-player crowding, exit exposure under fire and representative GPU performance remain unverified. A already wires `render_match(..., can_rematch)` and the existing rematch signal; keep both when changing the match view.
- Next: review using `res://tests/d/party_preview.tscn`, then collect human evidence in D5.
