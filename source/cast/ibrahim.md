# Ibrahim · Blender character

| Port Said | Fakeeh | Port Said at night |
| --- | --- | --- |
| ![Ibrahim in the tiled courtyard](ibrahim_portrait.jpg) | ![Ibrahim’s team bands at the college](ibrahim_fakeeh_full.jpg) | ![Router with the battery at full charge](ibrahim_night.jpg) |

Ibrahim’s turquoise hair streak, raised collar and lime sling carry through from his [lobby portrait](../../game/ui/ibrahim.png) to the playable model. His ear monitor leaves his eyes visible over the keyboard. Team bands wrap both sleeves.

## Edit and rebuild

1. Open [ibrahim.blend](ibrahim.blend) in Blender 5.3. Press F12 at frame 73 to render the cover pose. Frames 1, 25 and 49 show character select, the in-match grip and the bind pose.
2. Edit the meshes in **Ibrahim • skin** or the direct children of the named pivots in **Ibrahim • equipment**. Keep the 20 rest joints and bind transforms unchanged. The seven extra aerials are linked previews of **Aerial**. Keep its origin at the hinge.
3. Save, then run `python -B source/cast/build_ibrahim.py` from the repository root. Set `BLENDER` to the executable if Blender is outside the default Windows 5.3 folder and absent from PATH.
4. Let Godot reimport `ibrahim.glb`, `ibrahim_parts.glb` and `ibrahim_ink.png` together under `game/cast/`. Run `godot --headless --path game --script res://tests/c/c2_smoke.gd` to check the skin, part names, sockets, battery arcs and kit swap.

[The equipment script](../../game/cast/ibrahim_gear.gd) shares eight meshes between players. It mounts the monitor, router and keyboard and animates the aerials, battery display, keys, USB lead and emitter.

## Street Ink materials

Both characters use the [same exporter](export_cast.py). Edit the `Ink /` materials in Blender. Keep each shaded material’s color ramp at three constant steps. Flat colors repeat across all three rows of the exported palette. Use the `team` flag for team fabric and `lit` for lamps. The exporter records those flags in vertex alpha.

On palette-painted parts, the [game shader](../../game/cast/ink.gdshader) reads the palette column from U. V encodes [outline width](../../game/cast/outline.gdshader). Set the mesh object’s `pen` property in millimeters for the game and match it in the `stroke_width` point attribute in meters for the Blender preview. For example, a 4 mm outline uses `pen = 4` and `stroke_width = 0.004`.

## Matching the arenas

The [gameplay camera](../../game/core/play_camera.gd) draws a [Street Ink pass](../../game/fx/world_ink.gdshader) in Forward+. It uses changes in depth and surface normals to outline architectural edges. It grades the lit scene, including characters, with warmer highlights and cooler shadows. The effect fades near bright lights and in the distance. The HUD, kit viewer and reflection cameras skip this pass.

[Compare the same views with the effect off and on](street_ink_maps.jpg). Check Port Said’s sunlit courtyard and the reflections beneath Fakeeh’s night lights. Keep the map environment and sun settings unchanged when tuning the effect.

## Sound

Ibrahim uses effects only. The [stereo WAV bank](../../game/assets/audio/sfx) routes his sounds through Effects. The beam loops through its Godot import settings. Ping sends three positional cues to the caster and living teammates. See the [trigger inventory](../../docs/AUDIO.md).

The reload uses a single recording timed to the USB release and insertion. The beam has separate key press and release samples around a fading loop. Movement uses distance traveled for footstep timing. The jetty, its ramp and wooden crates use the timber group. Walking, running and sprinting have distinct levels and audible ranges. To check the sound transitions and plug animation in Solo Practice, run `res://tests/b/motion_audio_smoke.gd`.

## Review

Pick Ibrahim, press **Ready Up** and open **View Kit** beneath his name. Rotate the model and inspect both hands as well as the router. In Solo Practice use T in an open lane. Watch the keys while transmitting, the USB plug during reload and the antennas during the EMP warning. Run `res://tests/b/ibrahim_smoke.gd` for the combat rules and `res://tests/b/ibrahim_peer.gd` for three local ENet peers.
