# Ibrahim · Blender character

| Port Said | Fakeeh | Port Said at night |
| --- | --- | --- |
| ![Ibrahim in the tiled courtyard](ibrahim_portrait.jpg) | ![Full outfit with the blue team bands](ibrahim_fakeeh_full.jpg) | ![Router with the battery at full charge](ibrahim_night.jpg) |

Ibrahim keeps his original painted face, beard and teal silhouette. The cream shoulder panels and sun compass pick up Port Said’s stone and arch motifs. Dark cuffs, navy trousers and the smoke-tinted visor keep their outlines against Fakeeh’s bright walls. Team bands wrap the sleeves, with matching accents on the harness and heels.

## Edit and rebuild

1. Open [ibrahim.blend](ibrahim.blend) in Blender 5.3. Keep the two linked PNGs in `game/cast/`. Timeline markers at frames 1, 25 and 49 show character select, in-match grip and rest pose. The first two use the game’s post-IK bone transforms. The studio, sample keys and cable are preview props.
2. Edit the meshes in **Ibrahim • skin** or the direct children of the named pivots in **Ibrahim • equipment**. The seven extra aerials are linked previews of **Aerial**. Keep its origin at the hinge. Keep the 20 rest joints and bind transforms unchanged.
3. Save, then run `python -B source/cast/build_ibrahim.py` from the repository root. Set `BLENDER` to the executable if Blender is outside the default Windows 5.3 folder and absent from PATH. The launcher opens the saved scene in background mode and runs [export_ibrahim.py](export_ibrahim.py).
4. Let Godot reimport `game/cast/ibrahim.glb` and `game/cast/ibrahim_parts.glb`. Run `godot --headless --path game --script res://tests/c/c2_smoke.gd` to check the skin, part names, sockets, battery arcs and kit swap.

The body uses one skinned surface. The exporter offsets portrait U by one and packs team regions in vertex alpha. The equipment file stores eight meshes in pivot-local coordinates. Their vertex alpha identifies lights and graphite. `ibrahim_gear.gd` shares the meshes, attaches them to the existing sockets and animates the antenna pivots, charge arcs, keys, USB lead and emitter.

## Art direction

The built-in image generator made the portrait and two texture sources. The following are prompt summaries.

- `game/ui/ibrahim.png` · An original adult Syrian IT specialist with short swept dark hair, neat facial hair and a skeptical expression. Give him a teal visor and hoodie, a graphite router with illuminated antennas, comic ink over dimensional shapes, and a gold halftone circle on plum.
- `game/cast/ibrahim_face.png` · Paint the same character head-on in neutral diffuse light, with both ears visible, no glasses, an angular beard, expressive brows and half-lidded brown eyes. Center the facial landmarks for projection onto the sculpt.
- `game/cast/ibrahim_materials.png` · Create four equal, unlabelled quadrants. Use pine teal hoodie fabric, charcoal cargo twill, swept espresso hair and brushed graphite hardware with subtle red and cyan accents.

## Sound

OpenAI Sound produced six new readings by a fictional Syrian Arabic speaker and new effects for Ibrahim. The [stereo WAV bank](../../game/assets/audio/sfx) uses separate Voice and Effects sliders. The beam loops through its Godot import settings. Ping uses three positional cues delivered to the caster and living teammates. Both heroes use audio-only lines without dialogue captions. See the [trigger inventory](../../docs/AUDIO.md).

The reload uses a single recording timed to the USB release and insertion. The beam has separate key press and release samples around a fading loop. Movement uses distance traveled for footstep timing. The jetty, its ramp and wooden crates use the timber group. Walking, running and sprinting have distinct levels and audible ranges. To check the sound transitions and plug animation in Solo Practice, run `res://tests/b/motion_audio_smoke.gd`.

## Review

Pick Ibrahim and open **View Kit**. Rotate the model and inspect both hands as well as the router. In Solo Practice use T in an open lane. Watch the keys while transmitting, the USB plug during reload and the antennas during the EMP warning. Run `res://tests/b/ibrahim_smoke.gd` for the combat rules and `res://tests/b/ibrahim_peer.gd` for three local ENet peers.
