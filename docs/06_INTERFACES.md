# The seams between the four workspaces

Only A changes the project file, Input Map, shared types, networking and root composition. A0 defines the minimal shared names below and one running shell. Each owner implements a standalone preview without global dependencies. Keep temporary fixtures in the owner's tests folder. Add shared fields only when a real feature needs them.

## A0 · names to agree on

- Godot 4.8 Standard, Forward+, GDScript, Windows x64. Project path `game/project.godot`. Root scene `res://core/main.tscn`. Godot `res://` maps to the repository's game/ directory. Do not bundle documentation, handoffs or authoring sources in game/.
- 1 unit = 1 m. +Y is up. Local forward is −Z. The gameplay root sits at the feet. B's capsule is centered at Y 0.9, total height 1.8, radius 0.38. C's visual has no gameplay collision. Collision layer 1 world, 2 pawns, 3 zones. Camera and LOS respect solid world geometry.
- Input actions `move_left` A, `move_right` D, `move_forward` W, `move_back` S, `jump` Space, `dash` Shift, `fire` left mouse, `aim` right mouse, `reload` R, `melee` F, `skill` E, `shoulder` Q, `scoreboard` Tab, `menu` Escape. Mouse deltas stay local. Send bounded aim angles.
- Use these select IDs in order. `ibrahim akeel bajunaid omar weezly muath adham osama meshari abdulaziz`. Modes `receipts`, `left_on_read`, `hotspot`. Stable player slot 0–9, team 0 or 1 and -1 in FFA. FFA compares player identity, never team equality. A owns compatibility version and session mapping.
- Shared boundary for local tests. InputFrame carries seq, move, yaw, pitch, held and pressed flags. PawnState carries slot, kit, team, position, velocity, yaw, hp, shield, ammo and cooldowns. GameEvent carries event ID, host tick, kind, source, target, position and optional value. A defines simple typed local containers. Network encoding is separate. A0 needs no real networking.

## B · pawn and simulation

`res://combat/pawn.tscn` has a CharacterBody3D root, VisualRoot socket and a locally enabled camera rig. Provide step(input_frame, delta), apply_state(state) and read_state(). A instantiates the visual. B computes hit traces, damages, impulses and cooldowns on the host, emitting action events to A. Client prediction may run the same movement code. It never awards a KO locally. Provide only the functions used by the current task.

## C · visual and audio

`res://cast/avatar.tscn` has a Node3D root. Provide configure(kit_id, team), set_motion(speed, grounded, aim_pitch) and play_event(event). Use sockets HandR, HandL, Back and Head. Animation keys idle, run, jump, fire, melee, hit, ko and skill. Keep motion in place. A attaches it under B's VisualRoot. Effects and audio listen for validated events. A missing asset falls back to a mannequin or caption. No audio asset is required to score, spawn or connect.

## D · arena, rules and screens

`res://maps/food_court.tscn` has a Node3D root with Spawns/Team0, Spawns/Team1, Spawns/FFA and Hotspot. Use Marker3D children as spawn candidates. `res://modes/round_rules.gd` accepts host events and advances phases Lobby → Countdown → Live → RoundEnd → SetEnd or next Countdown. No networking in rules. `res://ui/shell.tscn` renders a local view, emits intents and never writes authoritative scores. A routes selection, ready, host, join, leave and rematch.

## A1–A4 · network decisions

Use a single listen host with 0–9 remote clients. A solo session is practice. Support balanced teams at every even count, one extra player on a side for odd counts, or FFA at any count above one. Start at 60 physics ticks/s, client intent up to 30/s and snapshots at 20/s. Tune with measured throughput. Use reliable delivery for acceptance, lobby changes, spawns, KO/score commits and round resets. Use sequenced, replaceable updates for motion. Number one-shot actions, acknowledge them and ignore duplicates. Reject invalid ownership, stale sessions, unsupported build, malformed ranges and excessive input. Recompute shots and charge clearance from authoritative positions. Never trust client-reported damage.

A handles ENet peers and routes validated inputs to B. B emits a KO. D updates score only on the host. A broadcasts the authoritative result. C plays the cue once and D updates the HUD. Repeated packets must not score twice. Never synchronize every tray or ragdoll. Clean round-owned hazards and timers before respawn or rematch as appropriate.

If an interface must change, agree on one example payload, land the small A contract first and test one producer and one consumer. Keep current consumers compatible while the transition is open.
