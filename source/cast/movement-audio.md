# Movement and combat audio

The [current trigger inventory](../../docs/AUDIO.md) covers every stereo WAV, including 40 surface and gait contacts, three takeoffs, five landings and three slides. These are new OpenAI Sound recordings. The pre-A17 pack measurements below are retained for historical comparison.

## A17 · Godot 4.8 engine output

The real-time [mix test](../../game/tests/b/audio_mix_smoke.gd) isolates Effects with Voice, Ambience and Music muted. Results are the loudest 80 ms on Master in dBFS RMS. The random draw and pitch can shift individual results.

| Action | Left | Right |
| --- | ---: | ---: |
| Walk | −27.4 | −27.4 |
| Sprint | −22.5 | −22.4 |
| Jump | −23.7 | −23.7 |
| Land | −22.4 | −22.4 |
| Blink | −23.7 | −23.0 |
| Runner 4 m right | −30.7 | −24.6 |
| Runner 4 m right behind cover | −34.2 | −28.1 |
| Runner 17 m right | −41.8 | −35.8 |

The left-hand case mirrored the right. A runner at 25 m and the two mute checks reached the test floor of −120 dBFS. In Settings, Own footsteps controls personal foot contacts, jump, landing and slide. Effects also covers other players and equipment. Ambience, Music and Voice each have independent controls.

## Historical comparison · v1.6.1

### Why the last build sounded quiet

The old test counted sound events. It still passed when the signal was too quiet to hear alongside a weapon. Personal footsteps were spatialised at the feet, several metres from the camera, with both distance roll-off and a low-pass filter. Blink had its own much louder playback path. On Omer the camera also sat farther back. The difference was audible in a capture of the public build.

These measurements compare the loudest 80 ms of each action on the stereo Master bus, in dBFS RMS. Both Windows packs ran the same Solo Practice input sequence at 44.1 kHz with Effects at 100%, voice muted for measurement and the camera following the player. Each column is one run. Variation in the recordings and pitch can move the result a few dB.

| Action | Ibrahim 1.6.0 | Ibrahim 1.6.1 | Omer 1.6.0 | Omer 1.6.1 |
| --- | ---: | ---: | ---: | ---: |
| Stone walk | -41.6 | -27.4 | -47.7 | -27.0 |
| Run | -37.0 | -24.3 | -39.8 | -23.8 |
| Sprint | -35.1 | -22.9 | -36.2 | -22.3 |
| Jump | -34.5 | -23.9 | -34.6 | -23.4 |
| Landing | -28.7 | -22.0 | -29.9 | -22.1 |
| Blink or rush | -7.0 | -20.6 | -12.7 | -22.5 |
| Fire | -17.5 | -23.0 | -39.1 | -22.6 |
| Reload | -16.4 | -21.4 | -36.0 | -21.3 |

### How to listen

- In Solo Practice, walk across stone and run onto the wooden jetty west of the two ramps. Jump on both surfaces. Listen for the sole leaving the ground, a pause, then the landing. Slide and jump out of the slide to check the fade.
- Move close to a wall and aim. The view moves in, but your volume and left/right balance should stay steady. In Settings, turn **Own footsteps** to zero. Other players, your weapon and your dash should still play. **Effects** at zero should silence them all. Dialogue has its own Voice bus.
- For a repeatable check, run `godot --headless --path game --script res://tests/b/audio_mix_smoke.gd` in real time. The test uses [AudioEffectCapture](https://docs.godotengine.org/en/stable/classes/class_audioeffectcapture.html) after the limiter and measures the stereo output. It checks the shuffle bags, takeoff, landing, Blink, settings, direction, distance and an intervening wall. `motion_audio_smoke.gd` separately checks movement timing, surface selection and reload transitions.
- A fixed run sample 4 m to the right measured -30.0 dBFS left and -24.0 right in the packed test. A wall reduced the right channel to -26.5. At 17 m it measured -35.1 and at 25 m it was silent. The additional practice captures with voices, attacks and ultimates had no clipped samples. Measurements cover the engine output before Windows, headphones or speaker processing.

### Design references and decisions

- [Riot’s audio director on footsteps](https://playvalorant.com/en-us/news/game-updates/ask-valorant-6/) explains the trade-off between distance perception and audibility during fights. We use one linear falloff with a hard range of 12 m walking, 22 m running and 30 m sprinting. The [Godot 3D player](https://docs.godotengine.org/en/4.8/classes/class_audiostreamplayer3d.html) keeps remote direction. The [listener](https://docs.godotengine.org/en/4.8/classes/class_audiolistener3d.html) is at the player's head and follows view yaw. One ray per in-range remote movement contact softens sound through cover. This is an approximation and does not simulate sound travelling around corners.
- The [Six Days audio team](https://www.sixdays.com/news/sitrep-audio-design) describes building variation across speed and surfaces. These 32 edited contacts include eight each for stone walk, run and sprint plus eight timber contacts. Each bank exhausts its recordings before repeating. Stride distance drives contact timing. Three takeoffs, three stone landings, two wood landings and three slide variations use separate selections. See the [CC0 source list](../../docs/MOVEMENT_AUDIO.txt).
- The [Apex Legends audio team](https://www.asoundeffect.com/apex-legends-sound/) discusses character-specific equipment sounds and hit feedback. Here a cloth rush, a heavier shoulder movement and a wireless zip distinguish the three dash styles. The existing Arabic dialogue remains intact. Hit confirmations come from validated local feedback and are rate-limited during sustained damage.
- [Godot’s hard limiter](https://docs.godotengine.org/en/4.8/classes/class_audioeffecthardlimiter.html) sits on Master at -1.5 dB. The slider for personal steps feeds Effects. This keeps the Effects mute effective and lets listeners adjust only their own movement between 0 and 1.5×.

The game includes edited effects only. No audio from another game is used. The packet format, damage, cooldowns and movement physics are unchanged.
