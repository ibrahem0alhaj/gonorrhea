# Ibrahim · asset notes

Run `python -B source/cast/build_ibrahim.py` from the repository root to rebuild `game/cast/ibrahim.glb`. The script uses the Python standard library and imports the existing mannequin exporter. Keep the same 20 joints and bind transforms so the base locomotion, slide and hit clips continue to work.

The character uses a sculpted mesh and two texture images. The face UVs address the front sheet, with U offset by one. The remaining UVs index the four materials or the solid palette. The ink pass combines warm highlights with a teal edge. `router_model.gd` and `ibrahim_gear.gd` assemble the visor, keyboard and original eight-antenna router. Both the lobby and the arena instantiate the same avatar. The bright sleeve stripe takes the team color during play.

## Art direction

The built-in image generator made the portrait and two texture sources. The following are prompt summaries.

- `game/ui/ibrahim.png` · An original adult Syrian IT specialist with short swept dark hair, neat facial hair and a skeptical expression. Give him a teal visor and hoodie, a graphite router with illuminated antennas, comic ink over dimensional shapes, and a gold halftone circle on plum.
- `game/cast/ibrahim_face.png` · Paint the same character head-on in neutral diffuse light, with both ears visible, no glasses, an angular beard, expressive brows and half-lidded brown eyes. Center the facial landmarks for projection onto the sculpt.
- `game/cast/ibrahim_materials.png` · Create four equal, unlabelled quadrants. Use pine teal hoodie fabric, charcoal cargo twill, swept espresso hair and brushed graphite hardware with subtle red and cyan accents.

## Sound

The Sound plugin produced six readings by one fictional Syrian Arabic speaker and the original sound effects. The game uses the edited mono WAVs with their Godot import settings. Voice and Effects follow separate sliders. The loop flag on the beam comes from its WAV import. Ping uses three separate positional cues delivered to the caster and living teammates. As of build 10 both heroes use audio-only lines, without dialogue captions.

The reload uses a single recording timed to the USB release and insertion. The beam has separate key press and release samples around a fading loop. Movement uses distance traveled for footstep timing. The jetty, its ramp and wooden crates use the timber group. Walking, running and sprinting have distinct levels and audible ranges. To check the sound transitions and plug animation in Solo Practice, run `res://tests/b/motion_audio_smoke.gd`.

## Review

Pick Ibrahim and open **View Kit**. Rotate the model and inspect both hands as well as the router. In Solo Practice use T in an open lane. Watch the keys while transmitting, the USB plug during reload and the antennas during the EMP warning. Run `res://tests/b/ibrahim_smoke.gd` for the combat rules and `res://tests/b/ibrahim_peer.gd` for three local ENet peers.
