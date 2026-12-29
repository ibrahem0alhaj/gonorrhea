# D21 · Unread Windows performance

Compared v1.11.2 (`ae3a95e`) with v1.11.3 on one RTX 4080 PC, Godot 4.8 Standard, Vulkan Forward+, 1920 × 1080, 4× MSAA. No change to render scale, sun or moon, shadow quality, ambient occlusion, fog, glow, scattering, reflections, or the post-process ink pass.

## Results

Before → after. Each row combines two 360-frame runs per build, after warm-up. Lower milliseconds are better. Frame is the wall interval between draws. GPU and render CPU measure the main viewport only. Tick brackets the node physics callbacks of a practice host. These stages overlap. The 1% low is 1000 divided by the mean of the slowest eight wall intervals in milliseconds. It is sensitive to outliers.

| View | Frame ms | GPU ms | Render CPU ms | Tick ms | 1% low FPS |
|---|---:|---:|---:|---:|---:|
| Home | 1.573 → 0.520 | 1.388 → 0.194 | 0.362 → 0.145 | 0.002 → 0.002 | 240 → 755 |
| Ready | 1.622 → 0.563 | 1.256 → 0.064 | 0.243 → 0.034 | 0.005 → 0.004 | 201 → 515 |
| Port market · day | 2.737 → 2.071 | 1.454 → 1.403 | 0.412 → 0.395 | 0.334 → 0.295 | 177 → 203 |
| Port bay · night | 2.391 → 2.241 | 1.169 → 1.083 | 0.221 → 0.251 | 0.284 → 0.313 | 191 → 201 |
| Port shop · night | 2.447 → 1.959 | 1.590 → 1.536 | 0.392 → 0.370 | 0.287 → 0.251 | 188 → 244 |
| College atrium · day | 2.832 → 2.790 | 1.891 → 1.826 | 0.271 → 0.306 | 0.298 → 0.344 | 178 → 136 |
| College library · night | 2.388 → 2.111 | 1.501 → 1.485 | 0.416 → 0.440 | 0.277 → 0.280 | 72 → 215 |
| College effects · night | 3.336 → 2.782 | 1.778 → 1.747 | 0.313 → 0.321 | 0.329 → 0.331 | 142 → 143 |

The atrium was the one route with worse 1% lows. A longer isolated pass of 2,160 frames per build gave 2.82 → 2.58 ms median and 5.36 → 5.19 ms at the 99th percentile, but 158 → 151 FPS for the slowest 1%. Keep this on the list for lower-end hardware. Fixed simulation steps, an uncapped off-screen window and a dummy audio driver make these comparisons useful for the test workload. They do not predict every player's frame rate.

| View | Visible / shadow primitives, thousands | Visible / shadow draws | Engine static / video memory, MiB |
|---|---:|---:|---:|
| Home | 426.1 / 679.3 → 0.0 / 0.0 | 22 / 26 → 0 / 0 | 187 / 764 → 179 / 348 |
| Ready | 469.5 / 695.8 → 0.0 / 0.0 | 35 / 50 → 0 / 0 | 193 / 1067 → 192 / 653 |
| Port market · day | 270.1 / 1202.2 → 247.7 / 936.2 | 8 / 31 → 29 / 101 | 193 / 767 → 193 / 761 |
| Port bay · night | 381.0 / 838.2 → 188.6 / 335.1 | 19 / 41 → 21 / 49 | 193 / 825 → 194 / 820 |
| Port shop · night | 471.4 / 1531.4 → 343.6 / 1218.9 | 25 / 70 → 39 / 140 | 193 / 825 → 194 / 820 |
| College atrium · day | 127.8 / 357.1 → 106.7 / 333.3 | 56 / 32 → 59 / 43 | 202 / 810 → 202 / 808 |
| College library · night | 128.1 / 442.3 → 122.2 / 397.1 | 81 / 34 → 86 / 51 | 202 / 810 → 202 / 808 |
| College effects · night | 130.6 / 494.4 → 130.6 / 494.4 | 52 / 66 → 55 / 75 | 203 / 810 → 203 / 808 |

Memory is sampled at the end of each route, with Home and Ready measured before first play. The Ready character renders in a separate viewport. The bay mirror took 0.156 → 0.154 ms and the atrium mirror took 0.371 → 0.361 ms. Draw counts can increase because smaller batches give each frustum and shadow cascade more opportunities to reject geometry.

## What changed

- The main viewport skips 3D only while the opaque home or party screen covers it. The lineup keeps its own camera. Match overlays keep the world. Home and Ready captures matched exactly. Static gameplay captures differed by at most 2 of 255 per channel. Timed effects vary with the randomized particles and audio.
- The arenas use spatial batches, shared vertices on planar faces, and packed transforms for rotated port scenery. The five-run headless construction medians went from 372 to 207 ms for Port Said and 138 to 83 ms for Fakeeh. These time scene creation and insertion, excluding file loading. Direct scenery vertex counts went from 925,749 to 707,845 and 381,780 to 284,328. The expanded triangle positions, collision shape data and transforms, and port lamp positions matched the baseline byte for byte.
- The sight has its own drawing layer. The HUD retains the other commands between snapshots except during fades. A separate 240-step test without inputs counted 780 → 60 full HUD draws over 720 display frames in each of three views. The bay and library screenshots matched.
- Each Omer can reuse up to 9 idle throws, 6 idle bursts and 16 idle sauce patches. Excess effects still play. Active objects return only on expiry or impact. A clear disposes all active and cached nodes. Average visual setup time per synthetic fan, three impacts and one patch was 0.406 → 0.251 ms across 60 batches. No change to damage, radius or server lifetimes.

## Multiplayer and tradeoffs

Two rendered local ENet processes at a 120 FPS cap moved, fired, swapped shoulders and turned around during a five-second sample per map. These checks covered the map and effect changes before the last HUD scheduling pass. Counts vary between runs, so use the traffic figures as a sanity check. No authority or wire changes.

| Route | Host / client median session tick ms | Host sent / received KiB/s | Events seen on both peers |
|---|---:|---:|---:|
| Port day | 0.69 / 0.31 → 0.67 / 0.31 | 10.56 / 1.54 → 10.72 / 1.63 | 64 → 71 |
| Fakeeh night | 0.68 / 0.29 → 0.66 / 0.25 | 10.42 / 1.56 → 8.31 / 1.30 | 68 → 67 |

The Omer night test also passed with a delayed client and a steady local observer. Full Internet matches, ten live players, lower-end GPUs and PvE AI loads remain unmeasured. Only a practice target was available. No visibility tests were added to gameplay, collision, projectile or network logic.

- **Occlusion.** Inset static box occluders avoided openings and glass. In the shop they cut visible primitives from 344k to 297k but raised render CPU from 0.45 to 0.84 ms. In the library they saved under 1k and raised it from 0.46 to 0.77 ms. The open bay gained nothing. Omitted.
- **Light baking.** Procedural surfaces lacked a second UV set. A trial unwrap at 0.25 m per texel took 6.13 s for selected port meshes and 2.62 s at the college. Their estimated footprints for a single eight-byte-per-texel lighting layer were 50.4 and 19.7 MiB before mipmaps or atlas packing. These are estimates from chart dimensions. No final bake or download-size claim. A test with local lights off saved about 0.34 ms of atrium GPU time but lost their appearance. A future hybrid prototype would need offline geometry, per-lighting-state assets and dynamic lights for actors. This build ships no lightmaps.
- **Other candidates.** Current materials and detail remain intact. Profile the opaque pass and atrium frame spikes on a slower GPU before changing LOD, shader cost or light budgets. No evidence here justifies tighter simulation or replication limits.

## Repeat the render comparison

Run the same [profile](../../game/tests/d/arena_profile.gd) against both imported snapshots. Use an existing writable folder and a unique output prefix. Close any practice host using UDP 17214. This starts a real local practice host. Use an isolated test profile.

```powershell
$profile = (Resolve-Path ./game/tests/d/arena_profile.gd).Path
& $godot --path ./game --windowed --resolution 1920x1080 --rendering-method forward_plus --audio-driver Dummy --disable-vsync --fixed-fps 60 --script $profile -- "$PWD/local/trial" 360 images
```

Omit `images` for timing only. The JSONL file contains one object per view. Each sample gives wall ms, main GPU ms, main render CPU ms, tick ms, visible and shadow primitives, visible and shadow draws, mirror GPU ms and mirror primitives, in that order. The physics monitor field is a periodic engine sample and can include map switching. Use the bracketed tick samples for per-frame comparisons. The fight injects local visual cues every 12 steps, without changing authoritative game state.
