# Omer · The Bucket Boss

The lobby calls him Omer. Keep the internal ID `omar` for existing roster data.

## Character

| Port Said | Fakeeh | Port Said at night |
| --- | --- | --- |
| ![Omer in the tiled courtyard](omar_portrait.jpg) | ![Full outfit on the college floor](omar_fakeeh_full.jpg) | ![Delivery pack with the sauce holster](omar_night.jpg) |

Omer wears a cobalt blue hoodie with the hood up, white cargo pants and red sneakers. The pouch pocket follows his fuller waist. His [lobby portrait](../../game/ui/omar.png) uses a close render of the same character. [See both characters in Port Said](ibrahim_omer.jpg).

## Edit and rebuild

1. Open [omar.blend](omar.blend) in Blender 5.3. Press F12 at frame 73 to render the cover pose. Frames 1, 25 and 49 show character select, a throw and the bind pose.
2. Edit **Omer • skin** and keep the 20 rest joints intact. In **Omer • equipment**, keep the origins of Pack, Lid, Flask, Bucket, Drum, Spicy and Spill. The lid rotates around its hinge. [Omer’s equipment script](../../game/cast/omar_gear.gd) mounts the parts and updates the ammo count. [The mesh cache](../../game/cast/bucket_model.gd) supplies the same models to live throws.
3. Save, then run `python -B source/cast/build_omar.py` from the repository root. Set `BLENDER` to your executable if Blender is outside the default Windows 5.3 folder and absent from PATH.
4. Let Godot reimport `omar.glb`, `omar_parts.glb` and `omar_ink.png` together under `game/cast/`. Run `godot --headless --path game --script res://tests/c/c2_smoke.gd` to check the skin, sockets, lid movement, sauce swap and ammo counts.

## Materials and logo

Omer shares [Ibrahim’s Street Ink material settings](ibrahim.md#street-ink-materials). The hoodie, bucket, sauce bottle and delivery pack use the [supplied chicken logo](../../game/cast/omar_badge.png). Keep the logo material’s `logo` flag and its active UV map. Blender uses the packed image and Godot reads the PNG directly. When changing the artwork, update both copies and check the lettering on the front and back in **View Kit**.

## Play check

In the lobby, pick Omer, press **Ready Up** and choose **View Kit** beneath his name. Drag the character, flip to the pack and zoom out. In Solo Practice press **T** to place a target. Test the sauce trail with **E**, hold right mouse to inspect the arc, then hold left mouse. Close with **C** and look for the red **F** prompt at a distance of up to 4.5 m. Try **V** with **E** on the next target.

## Audio

Omer uses effects only. His [sound effects](../../game/assets/audio/sfx) include a local confirmation when a throw heals a teammate.

| Event | File |
|---|---|
| Throw variants | `toss.wav`, `toss2.wav`, `toss3.wav` |
| Impact, heal, glaze and sauce patch | `crunch.wav`, `share.wav`, `sizzle.wav`, `sauce.wav` |
| Rush, meal and recovery | `rush.wav`, `meal.wav`, `heal.wav` |
| Bucket windup, impact, ultimate and refill | `bucket.wav`, `bonk.wav`, `buffet.wav`, `refill.wav` |

[Movement cues](../../game/assets/audio/sfx/motion) use recorded footfalls, cloth and a separate shoulder rush. Omer’s lower stride pitch and slower cadence distinguish him from Ibrahim. See the [mix notes and playback checks](movement-audio.md) and [recording credits](../../docs/MOVEMENT_AUDIO.txt).
