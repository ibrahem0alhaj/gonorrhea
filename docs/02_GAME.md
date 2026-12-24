# 10 Unread · the game

Ten fictional friends agree to meet for one quiet meal at Adham’s kebab shop in Port Said (بور صعيد). Someone has parked a tuk-tuk at the edge of the dry dock, a bucket has its own health bar and the group admin is still saying “real quick”. The best clip should be a clever play that looks completely ridiculous.

## The first five minutes

Host a private room, share the address, pick a mode and lock a character. Friends can trade picks in the lobby. Unique picks across the room. The host resolves simultaneous requests and offers the remaining picks immediately. Use ten separate placeholder identities while only two skills are complete. Label those sessions as mechanic tests.

Choose any character each round. After a 3 s countdown everyone moves. Aim for a KO every several exchanges. A missed shove leaves you exposed. A good shove can knock someone off the objective just before a voice note lands. No cutscene interrupts play. End the round with scores and one personal callback, such as “Most airtime • 12.3 s”. Allow 12 s for repicks. Rematch with the same group in one click.

## Three modes on the same map

| Mode | Players | Round | Set |
|---|---|---|---|
| Receipts | 2–10, teams of 1–5 | 1 point per enemy KO. First to 16 or most after 120 s. | First to 2 round wins or leader after 3 rounds. |
| Left on Read | Free-for-all, 2–10 | First to 8 KOs or highest count at 90 s. No teams. | Three rounds. Most total KOs wins. Break ties with fewer deaths, then share the win. |
| Hotspot | 2–10, teams of 1–5 | Hold the central Wi-Fi circle alone as a team to earn 1 point per second. First to 35 or leader at 120 s. | Same set rules as Receipts. |

Process all events for the final host tick before deciding. A tied team round gives neither team a win. If the set is tied after three rounds, play up to 30 s of sudden death. The first uncontested scoring tick wins. If both score in the same tick, continue. If still tied, share the result. Team sides change each round. Hotspot freezes while contested or empty. More bodies never increase its rate. No points for hitting allies, self-KOs or assists. FFA ties at the round cap do not grant bonus points.

Die, see who got you, respawn after 3 s. The host prefers a spawn behind cover and far from visible enemies. Spawn protection lasts at most 1.5 s and ends on attacking, using a skill or entering the active point. Protected players cannot score. Clear transient effects on death, keep remaining ability cooldown while dead, and reset all effects and cooldowns on a fresh round. No swapping characters mid-life. A single player can practice against a target. All group sizes use the same host, arena and round logic.

### Room size

| People including host | Receipts and Hotspot | Left on Read |
|---:|---|---|
| 1 | Solo practice, instant reset and targets | Practice only |
| 2 | 1v1 | 2 players |
| 3 | 2v1 | 3 players |
| 4 | 2v2 | 4 players |
| 5 | 3v2 | 5 players |
| 6 | 3v3 | 6 players |
| 7 | 4v3 | 7 players |
| 8 | 4v4 | 8 players |
| 9 | 5v4 | 9 players |
| 10 | 5v5 | 10 players |

Auto-split as evenly as possible with at most five per side. Show both rosters before Ready. Odd groups choose uneven casual play or FFA. Offer to rotate the extra player between rounds with everyone's consent. Track team points by team, individual stats by slot. Uneven results are excluded from balance samples. Do not give a hidden buff or force anyone to spectate. Offer swaps before starting and never silently move someone mid-round.

## B · starting combat values

| Control | Action and first tuning pass |
|---|---|
| WASD, mouse, Q | Run at 7 m/s relative to the camera, look around and swap shoulders. The camera pulls in before walls. |
| Hold Alt or Shift | Walk at 3.15 m/s or sprint at 9.45 m/s. Walking and aim take priority over sprinting. |
| Tap Ctrl | Slide once you reach running speed. Steer gently, brake with the opposite direction or jump to carry momentum. Downhill slides last longer. |
| Space | Jump about 1.2 m. The controller accepts a jump up to 95 ms after stepping off a ledge and buffers a press for 130 ms before landing. |
| C | Dash 4 m over 0.2 s with a 5 s cooldown. Walls stop a dash. |
| Left mouse, right mouse | Fire the foam blaster. Hold right for a tighter view. 20 damage, 0.18 s between shots, 45 m maximum. |
| R | Reload an 18-shot magazine in 1.35 s. Unlimited reserve. |
| F | Melee for 24 damage and a 3 m shove on open floor. Reach 2.2 m, 100° total arc, 0.12 s windup, one target, 1.1 s cooldown. |
| E | Use the signature skill shown in [the cast](03_CAST.md). |
| V, T | Network Outage for Ibrahim. In Solo Practice, T places a target ahead of the camera. |
| Tab, Esc | Hold or tap for the scoreboard. Release mouse for settings or leave confirmation. |

100 HP. Shared upright capsule 1.8 m tall, 0.38 m radius. No headshot multiplier. Five clean blaster hits take 0.72 s from the first hit. No random accuracy penalty or paid boosts. Check the camera aim point and trace from the muzzle so camera peeking cannot shoot through a wall. A visible melee swing requires line of sight. Give melee and firing a shared 0.25 s recovery after the swing. Prevent simultaneous offensive actions in one tick.

Only enemies take damage and knockback. Use a swept, collision-aware impulse. A 5 m launch can feel huge with a dust trail, swinging legs and a fast camera recovery. Keep full aim and restore steering within 0.2 s. For 0.65 s after a shove, further shoves deal normal damage with no extra displacement. No fall damage or instant ring-outs in the first court. Decorative trays, cups and ragdolls simulate locally without game collision.

[Ibrahim](03_CAST.md#ibrahim) uses the light profile. He walks at 3.5 m/s, runs at 7.65 m/s and sprints at 10.15 m/s. He gets a keyboard beam, Blink, Ping and a router EMP. The other nine use the standard values above. The heavy preset remains available for later tuning in [movement_profile.gd](../game/combat/movement_profile.gd). Run `res://tests/b/locomotion_smoke.gd` to compare them on both citadel ramps. All three share the same jump height. Ibrahim’s C travels up to 5 m.

## D · Port Said (بور صعيد)

The 108 × 76 m harbor spans three levels. Look for the Arabic signs for باب الغرب, باب الشرق, القلعة, كباب أدهم, الفنار and ورشة المراكب. The tuk-tuk by the east ramp provides low cover with open sides. Blue starts in the west by the shade gate. Orange starts in the east by the workshop. Each has five screened starts with two exits. Left on Read uses twelve distributed candidates. The host and every client construct the same streets and set dressing.

- **Citadel** — Climb 5.4 m on either outer road or one of the ramps from the square. The parapet overlooks the objective. The arcade below connects both flanks.
- **Souk** — The star marks the origin and the 4 m Hotspot radius. Fruit and pottery stalls break the long sightline. The western gate runs north to south and the eastern gate runs east to west.
- **Marina** — Drop 4.2 m into the dry dock or cross above on the timber jetty and stone causeway. The western loading ramp comes up behind the jetty cover. Cross through the lighthouse or follow the rope fence along the water. The dhows and islands beyond the fence are scenery.

Twelve buildings have open ground floors. Cut through the pottery shops, the palace, the lighthouse or Adham’s restaurant. The serving hatch and shop windows give ranged players a view outside. The stone arches and counters block shots. The upper floors are decorative. See the [surface material credits](PORT_NOOR_MATERIALS.txt).

Use `res://tests/d/arena_preview.tscn` to cycle starts with R or walk with V. Run `--headless --path game --script res://tests/d/arena_smoke.gd` to check the production geometry and pawn. Real group balance still needs player feedback.

## Scope control

First release includes one map, three modes and ten friends. Stay private. Skip voice chat infrastructure, accounts, matchmaking, paid content, vehicle simulation, complex destruction and grinding. Watch how long the group keeps choosing Rematch. Add experiments through [opportunities](../OPPORTUNITIES.md).
