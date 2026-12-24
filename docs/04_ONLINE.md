# One player hosts from Windows

The host plays in slot one and runs the authoritative match. Up to nine clients join. One room is enough. No rented server, match browser or host migration is planned. One person gets practice. Team modes cover 1v1 through 5v5 and every intermediate odd split. FFA takes 2–10. Every player gets the same versioned build. Prefer the friend with a stable wired connection, good upload and the lowest typical round-trip time to the group. Ibrahim can build releases even when someone else hosts.

## Network test ladder

| Test | What the group does | Evidence to keep |
|---|---|---|
| Two windows | Host one process and connect a second to 127.0.0.1 on UDP 28960. | Both see distinct players and the same scores. Verify joining, leaving, and a second round. |
| Same network | Connect from a second Windows PC to the host's private LAN address. | Both can shoot, shove and respawn. Disconnecting one client frees its slot. |
| Two homes | Use a restricted private overlay network or an already reachable UDP route. Test identical Windows exports. | Record ping, host and client views of a close shove, ten minutes of play, one rematch and any disconnects. |
| Full room | Exercise 2 through 10 slots including the host. Test an extra connection attempt with a local test client. | Ten unique slots, rejection when full, a complete 5v5 set and an FFA set. Test host departure and return to menu. |

**Do the two-home test early.** A loopback pass proves basic replication. It cannot establish acceptable latency across the internet. Godot's high-level ENet transport uses UDP. A room code alone cannot make a host reachable behind a router. [Godot multiplayer and hosting](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html)

## Suggested first across-home route

For a private noncommercial group, [ZeroTier Personal](https://www.zerotier.com/pricing/) currently lists 10 devices and one network. Ten players using one PC each fill the plan exactly. Check current terms before choosing it. This is an optional third-party network connection that each player must agree to. It adds a virtual network adapter. It does not provide the game or a server.

1. Start with only the host and one remote friend. Follow [ZeroTier's network guide](https://docs.zerotier.com/start/) and [official download](https://www.zerotier.com/download/). The host or designated admin creates a private network. Each participant installs the client on their play PC and joins the network ID shared privately.
2. The admin verifies each device ID with its owner before authorizing it. Keep membership private, leave file sharing off and avoid bridging home networks, exposing remote desktop, or enabling default routing. Treat members like other machines on a shared LAN. Remove old devices and leave the network when done.
3. Once the game exists, choose Host, select the intended local interface, choose a mode and set a fresh join secret. Share the host's **managed ZeroTier IP**, the game port and the secret directly with the group. Clients use Join by IP. The network ID and host IP are different values.
4. Keep Windows Firewall enabled. If needed, the owner can approve a narrowly scoped exception for the specific game executable, interface and expected peers. Remove it when unused. Avoid broad inbound rules, router DMZ and disabling protections. [Microsoft firewall advice](https://support.microsoft.com/en-us/windows/security/firewall/risks-of-allowing-apps-through-windows-firewall)
5. Test a round with the second home before adding the other eight PCs. On failure check identical build IDs, authorized device entries, correct managed address, game port, local firewall scope and whether Host is actually listening. A working ping alone does not validate the game.

If the group declines extra software, a host with a reachable public address and authority over their router can evaluate a scoped UDP route with their ISP. Carrier-grade NAT or unmanaged building networks can prevent inbound hosting. Try another consenting host or plan a relay separately if neither route works. No automatic port opening, paid server or router change is part of the starter plan.

## Design for a bad evening

- Join by IP first. Host approval and a fresh room secret help manage admission. Treat plain ENet as trusted-group transport. Do not send account passwords or personal information. A game secret alone does not encrypt traffic.
- Lobby shows build, mode, occupancy, ping, pick and ready state. Joining a live set queues the player for the next round if a slot is available. A missing player cannot hold the room hostage.
- Before each round the host validates ready players and mode. A mid-round dropout removes that player's effects and avatar. Keep the remaining round playable. Offer a lobby return if fewer than two remain. Rebalance between rounds only by agreement or restart the set. FFA requires at least two players.
- When the host quits, everyone returns to the menu with a plain explanation and an easy way to host again. Never silently promote a client. Reserve reconnect tokens and host migration for later.
- A release ZIP contains the exported game, its data and required support files, version, controls, credits and licenses. Leave planning documents and raw assets out. Test on a clean Windows account without Godot. Include [Godot's license](https://godotengine.org/license/) and relevant third-party notices with distribution.
