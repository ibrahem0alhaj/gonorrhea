# 10 Unread · Audio audit

All 170 recordings in [the game bank](../game/assets/audio) are original OpenAI Sound performances. The release assets are stereo, 48 kHz, 16-bit PCM WAVs. They include 141 effects, 13 Arabic lines, ten environmental loops and six instrumental loops. The beam also loops. The bank occupies 64,111,964 bytes before Godot packaging.

The audit covered the tracked audio files, imports, scene references, runtime players and game, UI and map events at base `c0b19f3`. The previous 91 WAVs and their import files were removed. The base contained no Web Audio oscillator, procedural noise buffer, synthesis function or generated-audio fallback. Wave and trigonometric functions that animate meshes, simulate movement or shade water do not produce audio.

## How to read the inventory

Each name below is a WAV filename without its extension. The [explicit preload list](../game/audio/sound_bank.gd) gives every complete path. General effects live under `sfx/`, foot contacts under `sfx/motion/`, dialogue under `sfx/voice/`, and environmental and score loops under `ambience/` and `music/`. An interaction can use the same cue in multiple places. Multiple filenames in a row are alternate performances of that event.

## Menus and lobby

| Trigger | WAV |
| --- | --- |
| Pointer over an enabled button, keyboard focus on a button, slider or text field | `ui_focus` |
| Ordinary button activation, opening a dropdown, kit turn and zoom buttons, display apply and other actions without a more specific cue | `ui_press` |
| Checkboxes, camera shake, time of day, uneven teams and rotation consent | `ui_toggle` |
| Adjust sensitivity, aim sensitivity, Music, Ambience, Effects, Voice or Own footsteps | `ui_slider` |
| Open Join, F1 controls, settings, pause menu or kit viewer | `ui_open` |
| Back, cancel, leave queue, close a panel, Escape, resume, return to lobby, unready or dismiss the scoreboard | `ui_back` |
| Host, join, reconnect, commit a name, accept a dropdown or display change, start, rematch, begin or complete an update | `ui_confirm` |
| Blank address, host or join failure, lost host, admission rejection or timeout, failed or unavailable update, blocked practice target | `ui_error` |
| Pick a kit, mode, arena or team swap | `pick` |
| Ready up | `ready` |
| Local entry or increase in visible party size | `join` |
| Local exit or decrease in visible party size | `leave` |
| Open the scoreboard by holding or tapping Tab | `board` |

## Round, objective and condition changes

| Trigger | WAV |
| --- | --- |
| Each positive countdown second | `countdown` |
| Start live play, including practice | `go` |
| Cross ten seconds remaining outside practice | `clock` |
| Enter sudden death | `sudden` |
| Hotspot becomes neutral | `zone_open` |
| Local team takes Hotspot | `zone_own` |
| Opposing team takes Hotspot | `zone_enemy` |
| Hotspot becomes contested | `zone_contest` |
| The local team or free-for-all player gains points | `score` |
| Health crosses down to 25 HP or less while alive | `danger` |
| Local knockout | `down` |
| Return to life within the round | `respawn` |
| Round or set victory | `win_round` |
| Round or set loss | `lose_round` |
| Draw or no single set winner | `draw` |
| Skill becomes available | `ready_skill` |
| Battery full and ultimate lock and outage cleared | `ready_ult` |
| Buffet, Hot Sauce or Sole Mate expires | `ability_end` |
| Shield depleted or expires on the local player | `shield_end` |
| Local player starts burning | `scorch` |
| Local player enters an Ayran slow | `slow` |
| Local player marked by a scan | `marked` |
| Local player enters an EMP outage | `disrupted` |

## Movement and general combat

| Trigger | WAV |
| --- | --- |
| Walk on stone or paving | `stone1`, `stone2`, `stone3`, `stone4`, `stone5`, `stone6`, `stone7`, `stone8` |
| Run on stone or paving | `run1`, `run2`, `run3`, `run4`, `run5`, `run6`, `run7`, `run8` |
| Sprint on stone or paving | `sprint1`, `sprint2`, `sprint3`, `sprint4`, `sprint5`, `sprint6`, `sprint7`, `sprint8` |
| Walk, run or sprint on the wooden jetty, its timber ramp or tagged wooden props | `wood1`, `wood2`, `wood3`, `wood4`, `wood5`, `wood6`, `wood7`, `wood8` |
| Walk, run or sprint on Fakeeh terrazzo | `tile1`, `tile2`, `tile3`, `tile4`, `tile5`, `tile6`, `tile7`, `tile8` |
| Jump takeoff | `jump1`, `jump2`, `jump3` |
| Hard-surface landing, weighted by fall speed | `land1`, `land2`, `land3` |
| Timber landing | `deck_land1`, `deck_land2` |
| Grounded slide start, with a short fade on interruption | `slide1`, `slide2`, `slide3` |
| Standard dash outside the two specialist kits | `dash` |
| Aim in or out | `aim` |
| Swap camera shoulder | `shoulder` |
| Successful practice target placement or reposition | `target` |
| Standard foam shot | `foam1`, `foam2`, `foam3` |
| Standard melee shove | `shove` |
| Empty trigger outside reload and Buffet | `dry` |
| Standard weapon reload | `magazine` |
| World impact on a damaged avatar | `impact` |
| Local confirmed damage, including practice hits | `tag` |
| Local confirmed elimination, including practice knockouts | `finish` |
| Local confirmed healing or a recovery tick from Omer’s meal | `heal` |

## Ibrahim

| Trigger | WAV |
| --- | --- |
| Beam press | `key_down` |
| Sustained transmission, one loop per active emitter | `beam` |
| Release the beam during play | `key_up` |
| USB removal and reinsertion during reload | `plug` |
| Keyboard melee contact | `clack` |
| Blink movement | `blink` |
| Cast a successful scan | `scan` |
| Private positional scan snapshots heard by the caster and eligible teammates | `ping` |
| No target in scan range | `no_signal` |
| Marked-target refund | `bars` |
| Begin EMP windup | `boot` |
| EMP pulse | `emp` |
| Cancel a pending EMP | `cancel` |

## Omer

| Trigger | WAV |
| --- | --- |
| Drumstick throw or fan volley, one sound per launch | `toss`, `toss2`, `toss3` |
| Portion strikes a surface or opponent | `crunch` |
| Portion heals an ally | `share` |
| Apply Hot Sauce | `sizzle` |
| Sauce patch lands | `sauce` |
| Begin Whole Bucket windup | `bucket` |
| Bucket lands, with a quieter miss | `bonk` |
| Belly Rush dash | `rush` |
| Refill the bucket | `refill` |
| Start Open Buffet | `buffet` |
| Meal begins on a qualifying refill | `meal` |

## Other kits

| Trigger | WAV |
| --- | --- |
| Meshari charge windup | `charge_tell` |
| Meshari rush begins | `charge_rush` |
| Meshari charge hits a player or is blocked | `charge_stop` |
| Akeel activates Credit Limit | `shield` |
| Muath casts Rescue on himself or an ally | `rescue` |
| Weezly activates Sole Mate | `speed` |
| Weezly connects a boosted kick | `kick` |
| Bajunaid arms Taped Burst | `tape` |
| Taped Burst detonates | `burst` |
| Adham places an Ayran spill | `spill` |
| Osama leaves a decoy at the departure point | `decoy` |
| Osama lands after Glitter blink | `glitter` |
| Abdulaziz starts a Voice Note | `record` |
| Voice Note releases its pulse | `pulse` |

## Arabic dialogue

| Trigger | WAV |
| --- | --- |
| Ibrahim places a practice target | `accept` |
| Ibrahim finds a scan target | `hunt` |
| Ibrahim is knocked out | `lag` |
| Ibrahim knocks out a player or practice target | `task` |
| Ibrahim starts the EMP windup | `outage` |
| Ibrahim wins a set | `win` |
| Omer heals an ally with a portion | `enjoy` |
| Omer dashes | `move` |
| Omer activates Hot Sauce | `spicy` |
| Omer throws Whole Bucket | `catch` |
| Omer opens the Buffet | `open` |
| Omer places or defeats a practice target or wins a set | `fresh` |
| Omer starts reloading an empty bucket | `empty` |

## Ambience

| Trigger | WAV |
| --- | --- |
| Port Said outdoor bed by day | `port_day` |
| Port Said outdoor bed by night | `port_night` |
| Market square and awnings, layered over the outdoor bed | `souk` |
| Exposed upper citadel and ramp approaches | `citadel` |
| Covered fort gallery, guard houses, shops, grill, palace and lighthouse, with the outdoor bed reduced | `arcade` |
| Marina, docks and waterfront, following the nearest point on the water within 27 m | `quay` |
| Fakeeh central atrium by day | `atrium` |
| Fakeeh central atrium by night | `atrium_night` |
| Medical library beyond the north doors | `library` |
| Simulation centre beyond the south doors | `simulation` |

## Music

| Trigger | WAV |
| --- | --- |
| Launch, home, joining, reconnecting or waiting without a pawn | `menu` |
| Party setup and between-round kit repick | `lobby` |
| Solo Practice | `practice` |
| Countdown and live play in Receipts, Hotspot and Left on Read | `match` |
| Sudden-death play | `overtime` |
| End of the final round and set results | `results` |

## Playback policy

- [AudioManager](../game/audio/audio_manager.gd) follows the local lobby, phase, objective, health, kit timers and inputs. Hit feedback follows confirmed events. Presentation code reads the existing replicated state and sends no audio packets. Setting a score, phase or status to the same value again does not restart it.
- [Interface audio](../game/audio/interface_audio.gd) follows keyboard, pointer and controller focus and binds controls added later. Specific actions take precedence over the ordinary press. Disabled controls, text entry, continuous camera or kit rotation, menu redraws, unchanged selections and input echoes do not get additional per-frame sound. Leaving and reconnecting have distinct state feedback.
- [Loop transitions](../game/audio/loop_pair.gd) use two players per music, main ambience or detail layer. Transitions last 520 ms for music, 700 ms for the main bed and 650 ms for Port detail. The waterfront fades over 500 ms. Port rooms use the transforms from the same geometry that builds the map. Fakeeh switches beyond 12.65 m from centre along Z and returns inside 11.85 m. The gap prevents chatter at the doors. Arena sound is active during countdown and play. Opening settings or the scoreboard keeps the underlying game mix running.
- **Music** uses −7 dB for the menu, −9 for lobby and results, −13 for practice, −16 for a regular match and −15 for overtime. **Ambience** starts at −17 dB, with the Port exterior at −26 dB inside a room. **Effects** handles UI, alerts and world action. **Own footsteps** is a child of Effects. **Voice** stays independent. The five sliders persist. Existing saves initially inherit the Effects setting for Ambience. The master limiter ceiling is −1.5 dB.
- [World cues](../game/fx/game_mix.gd) share eight personal and twenty spatial transient slots. Repeated attacks and impacts use randomized playback rates bounded to 0.93–1.07 and gain offsets from −0.85 to +0.65 dB. The UI and status pool has eight slots, two reserved from quiet actions. Marker sounds have their own cooldowns. Each avatar keeps at most one visual cue of each kind, one beam where applicable, one reload, one slide and three alternating foot voices.
- [Movement](../game/fx/motion_audio.gd) uses travelled distance, eight-contact shuffle bags and a 150 ms minimum separation. Walk, run and sprint reach 12, 22 and 30 m. Remote steps pan and soften behind cover. Personal steps stay centred across camera changes. Jump, slide, dash, teleport corrections, standing still and prediction replay do not add extra foot plants. Equipment timing follows the reload clock. Interruptions stop the affected recordings.
- [Dialogue](../game/fx/ibrahim_lines.gd) uses one local channel and two newly saved fictional voices, Syrian Arabic for Ibrahim and Egyptian Arabic for Omer. The performances were trimmed and edited, including Omer’s buffet call. Incidental lines yield to a playing line, a 7.5 s gap and a 32 s per-line cooldown. EMP, Buffet and Ibrahim’s win call can interrupt. A triggered line can therefore be intentionally suppressed.
- A stopped cast, expired decoy, departed marker, missed charge at full range, inactive prop or cleared projectile does not create a phantom impact. Motion and loop sources stop or fade when their state ends. A terminal round hands off to the set result without announcing the outcome twice. No music or dialogue is generated during play.

## Checks and review

Use Godot 4.8 Standard with the imported game. From the repository, run `godot --path game --headless --script res://tests/a/game_audio_smoke.gd` in real time. It checks every import, unlisted WAVs, slider persistence, map transitions, score and status alerts, music state, cooldowns, pitch and gain bounds, voice limits and mixer output. The menu, movement, spatial mix, duel, Hotspot and delayed hero fixtures cover the other event paths.

For a repeatable three-world audio check, run `res://tests/b/ibrahim_peer.gd` and `res://tests/b/omar_peer.gd` separately with `-- --steady-observer` after the script path. This test-only switch holds the direct loopback spectator’s ENet throttle steady. The player still goes through the 65–75 ms one-way jitter relay. With default ENet settings the direct observer sometimes misses the beam or heal assertion window on both the original and rebuilt game. The opt-in test leaves the normal transport and assertion timing unchanged.

- All 170 WAVs were auditioned and checked for two active, distinct channels. At fourfold oversampling the highest file peak was −1.27 dBTP. Every one-shot reached 1% of its own peak within 0.40 ms. That measures leading audio, independent of the OS and hardware buffer.
- All 17 loops use forward looping in Godot. Score edits use matched musical phrases. Environmental loops use overlapping ambience. In the edited WAVs the largest boundary step was 0.516 times that loop’s internal 99.9th-percentile sample-to-sample change. Auditioned the transitions on repeat.
- A 100-request burst admitted 28 transient voices. The master peaked at −10.78 dBFS in a reference run. Levels vary with the random takes. See [movement checks](../source/cast/movement-audio.md) for distance, cover and mute results.
- A 21.4 s local Forward+ recording of scripted Solo Practice inputs covers Ibrahim in Port Said and Omer in Fakeeh. The combined stereo recording measured −22.0 LUFS integrated and −5.6 dBTP. It contains the actual game mix. Movie capture, raw takes and private voice data stay outside the game pack.
- In Solo Practice, place a target, run, fire, reload and use an ultimate. Move each mix slider independently. At the Port lighthouse listen for the outdoor bed and water to soften inside. Check that the last slider stays inside Controls & Audio. Physical speaker latency and a live internet party require separate listening tests.
