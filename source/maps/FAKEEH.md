# Fakeeh · فقيه

The lobby names the arena **Fakeeh** (فقيه). The host chooses Day or Night. The map is a fictional indoor arena inspired by Fakeeh College for Medical Sciences in Jeddah. Its floor plan, routes and room placement were designed for play.

## Playing the map

- From the wing signs at either spawn, move around the lift bank to the library or simulation entrance. The closed elevator doors face the atrium. The full shafts shield the team starts.
- Four timber ramps lead up to two galleries. Cross behind cover or drop through a central opening. A lower path under each gallery runs into the adjoining wing.
- On the ground floor, a mint and white heartbeat marks the center of the capture zone. Follow the book signs to the library or the heart signs to the simulation rooms. The Jeddah murals and water walls break up the long angle through the atrium.
- In the library, turn between the shelves or take cover at the study desks. Each screen faces a chair on the window side. The clinical lab has wall monitors and stools at the counters. There is room to circle the beds even with Omer.
- Night increases the density of the cool white volumetric fog. Both times of day use the same collision and spawn points.

## Visual references and credits

Compare the Street Ink arenas by [day](street_ink_day.jpg) and [night](street_ink_night.jpg). Each pair uses the same camera and lighting. The left side shows the camera treatment from #41. The right shows the new geometry, materials and skies under that camera.

The [college's event photos](https://www.fakeehcollege.edu.sa/events/world-diabetes-day-december-2024) informed the raised color tiles behind reception. The [simulation and clinical skills center](https://www.fakeehcollege.edu.sa/news/under-the-patronage-of-the-deputy-governor-of-makkah-region-and-on-his-behalf-jeddah-governor-inaugurates-the-simulation-and-clinical-skills-center-at-fakeeh-college-for-medical-sciences) inspired the lab. The scenery is generated in Godot. No reference photos ship with the game.

- [Terrazzo Tiles](https://polyhaven.com/a/terrazzo_tiles) and [Oak Veneer 01](https://polyhaven.com/a/oak_veneer_01) use the 1K diffuse maps from Poly Haven under [CC0](https://polyhaven.com/license).
- [Tajawal Bold](https://fonts.google.com/specimen/Tajawal) by Boutros International provides the Arabic title, signs and objective in Fakeeh. The [font license](../../game/maps/lettering/tajawal/OFL.txt) ships with the export. Barlow Semi Condensed SemiBold provides the English title and signs. Port Said keeps Aref Ruqaa for Arabic.

## Focused checks

From the checkout root, run Godot 4.8 Standard with `--path game` and the following arguments.

| Check | Arguments |
| --- | --- |
| Door surfaces, screens, seating, signs, lift depth, spawns, movement, camera, lines of sight and capture | `--headless --script res://tests/d/college_smoke.gd` |
| Map chooser, readiness, practice and room reset | `--headless --script res://tests/d/match_ui_smoke.gd` |
| Two processes on loopback | `--headless --script res://tests/d/score_peer.gd -- --host --college` then the same with `--client` instead of `--host` |
| Forward+ day and night views in the ignored build folder | `--windowed --resolution 1920x1080 --script res://tests/d/college_preview.gd` |

Append `-- --cards` to the preview command only to refresh both lobby images. The common map scene contains the spawn banks and objective. Only the active map supplies geometry, lighting, and a reflection camera. The reflection uses a reduced-resolution view of the atrium or marina and skips the overhead lobby view.
