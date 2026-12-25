# Omer · The Bucket Boss

The lobby calls him Omer. Keep the internal ID `omar` for existing roster data.

## Character

| Port Said | Fakeeh | Port Said at night |
| --- | --- | --- |
| ![Omer in the tiled courtyard](omar_portrait.jpg) | ![Full outfit on the college floor](omar_fakeeh_full.jpg) | ![Delivery pack with the sauce holster](omar_night.jpg) |

Omer keeps his painted grin, curls and broad orange puffer. The cream and burgundy chevron leads into the team bands on his chest and sleeves. Dark piping outlines them against Fakeeh’s white walls. The rooster badge ties the bucket to the insulated pack, with two lights for the sauce and buffet states. [See both characters in Port Said](ibrahim_omer.jpg).

## Edit and rebuild

1. Open [omar.blend](omar.blend) in Blender 5.3. Keep the two linked PNGs in `game/cast/`. The timeline marks character select at frame 1, a throw at 25 and the rest pose at 49. The first two use poses captured from the game after hand placement.
2. Edit **Omer • skin** and keep the 20 rest joints intact. In **Omer • equipment**, keep the origins of Pack, Lid, Flask, Bucket, Drum, Spicy and Spill. The lid rotates around its hinge. [Omer’s equipment script](../../game/cast/omar_gear.gd) mounts the parts and updates the ammo count. [The mesh cache](../../game/cast/bucket_model.gd) supplies the same models to live throws.
3. Run `python -B source/cast/build_omar.py` from the repository root. Set `BLENDER` to your executable if Blender is outside the default Windows 5.3 folder and absent from PATH. [The shared exporter](export_cast.py) writes [the skinned model](../../game/cast/omar.glb) and [seven equipment meshes](../../game/cast/omar_parts.glb).
4. Let Godot reimport both files, then run `godot --headless --path game --script res://tests/c/c2_smoke.gd` to check the skin, sockets, lid movement, sauce swap and ammo counts.

## Play check

In the lobby, pick Omer and choose **View Kit**. Drag the character, flip to the pack and zoom out. In Solo Practice press **T** to place a target. Test the sauce trail with **E**, hold right mouse to inspect the arc, then hold left mouse. Close with **C** and look for the gold **F** prompt at point-blank range. Try **V** with **E** on the next target.

## Audio

OpenAI Sound generated Omer’s new effects and a fictional Egyptian Arabic voice. The game plays his seven edited [voice lines](../../game/assets/audio/sfx/voice) on the local Voice bus. Spatial effects use Effects. There are no spoken-line captions. [The shipping WAVs](../../game/assets/audio/sfx) include the following cues.

| Event | File |
|---|---|
| Share a drumstick | `enjoy.wav` |
| Belly Rush | `move.wav` |
| Hot Sauce | `spicy.wav` |
| Whole Bucket | `catch.wav` |
| Open Buffet | `open.wav` |
| Place or defeat a practice target, or win a set | `fresh.wav` |
| Empty refill | `empty.wav` |
| Throw variants | `toss.wav`, `toss2.wav`, `toss3.wav` |
| Impact, heal, glaze and sauce patch | `crunch.wav`, `share.wav`, `sizzle.wav`, `sauce.wav` |
| Rush, meal and recovery | `rush.wav`, `meal.wav`, `heal.wav` |
| Bucket windup, impact, ultimate and refill | `bucket.wav`, `bonk.wav`, `buffet.wav`, `refill.wav` |

[Movement cues](../../game/assets/audio/sfx/motion) use recorded footfalls, cloth and a separate shoulder rush. Omer’s lower stride pitch and slower cadence distinguish him from Ibrahim. See the [mix notes and playback checks](movement-audio.md) and [recording credits](../../docs/MOVEMENT_AUDIO.txt).

## Image generation

OpenAI ImageGen produced the three source images below. The lobby portrait references the existing Ibrahim portrait and the group key art. The face reference uses Omer’s portrait. The model geometry, skin weights, attachments, props, throw effects and motion are built separately in code.

### [Lobby portrait](../../game/ui/omar.png)

> Create one square 1:1 final character selection portrait for our own game 10 Unread. First image is the roster style target, second image is the character reference. Replace the man in the first image completely with ONLY the big smiling man with the orange puffer and curly hair at the top center of the second image. Make him an expressive fictional Egyptian guy around 29, extremely heavyset with a handsome round face, plump cheeks, double chin, warm tan complexion, tight dense dark brown short curls, short dark stippled stubble, heavy eyebrows, open brown eyes with a clever happy look, huge laughing grin. He wears an enormous bright pumpkin orange quilted down jacket with high folded puffy collar and dark plum backpack straps. Holds his signature red-and-white vertical striped chicken bucket with one chunky crisp golden drumstick emerging in the lower left corner. Match the first image's close up crop over shoulders, large dimensional expressive head, bold dynamic ink contour, angular comic-book shadow shapes and subtle screenprint halftones, warm honey key light from the right, cyan edge on left, gold halftone circle on dark plum background. Authored graphic design. The entire hair silhouette should fit. Head is the focal point occupying about 70 percent of the frame. Keep his eyes uncovered and mouth and chin visible. No other people, no eyewear, no logos, no writing or HUD.

### [Face reference](../../game/cast/omar_face.png)

> Make a flat front-facing symmetric head albedo reference sheet from the character in the supplied game portrait. Vertical portrait aspect ratio, straight-on, uncropped entire head filling most of the image from top of hair to base of neck. Looking straight at the camera with no tilt, no perspective foreshortening. It is essential that both ears appear equally on either side. Same character with his very broad cheeky round face, double chin, light dark stubble, natural warm tan skin, button nose, both brown eyes open, thick expressive eyebrows, dark short curly top, broad confident friendly smirk with upper teeth showing. Stylized bold ink outlines, polished graphic animated 3D comic-book game art, matte diffuse even lighting, facial linework and color only. No rim light or hard cast shadow. Plain flat warm tan background matching skin. No shoulders in frame. No clothing or props, no text, no colored backdrop, no other angles. Align nose, chin and forehead exactly on center axis. This is for projection onto a mesh.

### [Fabric and hair atlas](../../game/cast/omar_materials.png)

> Production texture atlas for a stylized comic book action game character. Square image exactly two by two equal RGB diffuse material swatches touching directly edge to edge in a strict 2x2 grid. Top left quadrant is vibrant orange nylon puffer fabric with a fine crosshatch weave, subtle drawn creases running diagonally. Top right is charcoal almost black sports jogger cotton with fine twill. Bottom left is a densely packed dark chocolate afro curl hair texture, short rounded curls with deep espresso and auburn highlights, painted comic book curls, clearly reads as stylized curly brown-black hair. Bottom right burgundy red insulated delivery bag ripstop with small seams and micro stitching. All materials viewed head on as flat tileable albedo textures, subtle hand inked animation details, even color strength with no large shadows and no perspective. No objects, no garments, no people, no lettering, no labels, no logos, no gaps, absolutely no borders.
