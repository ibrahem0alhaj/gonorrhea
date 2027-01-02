# Windows updates

Open `Unread.exe` from a writable folder. The game starts directly. Select **Update** on the Host / Join menu to check for an approved stable Windows x64 build. The bar tracks downloaded bytes. A verified upgrade restarts at the menu automatically. Settings stay in the game's existing `user://accessibility.cfg`.

For a first install, download the Windows EXE from [the latest public release](https://github.com/ibrahem0alhaj/gonorrhea/releases/latest). The original Desktop version is build 1. The illustrated main menu ships in build 2, the first signed public release. Build 3 introduced Port Noor. Build 4 opens twelve buildings and changes collision. Build 5 updates the lobby, combat HUD, scoreboard and display controls. Its network messages include damage and shove cooldowns. Build 6 renames the map Port Said (بور صعيد), changes cover and replaces the combat HUD. Build 7 adds sprint, walk and slide inputs, moves dash to C and updates movement replication to wire version 10. Build 8 adds Ibrahim’s kit, team sonar and a practice target. It uses wire version 11 for held fire, Blink, beam endpoints and EMP state. Build 9 adds surface-specific footsteps, revises movement and weapon sounds and gives Ibrahim 50 cells at 6.75 damage per hit. Its compatibility check keeps older clients out of build 9 matches. Build 10 (v1.6.0) adds Omer, a night setting for Port Said, revised aiming, a bar-only health display and quieter footsteps. Wire 12 adds per-hero combat timers and the host’s lighting choice. Build 11 (v1.6.1) replaces movement audio, revises the combat mix and adds an Own footsteps control. It keeps the build 10 network protocol. Build 12 (v1.7.0) adds Fakeeh (فقيه) in Jeddah and updates lighting on both maps. Wire 13 carries the host’s map choice. Build 13 (v1.7.1) adds seating and deeper lift shafts in Fakeeh. It keeps wire 13 and checks the build because the collision changed. Update hosts and guests together. The game checks anonymously only when asked. A missing or unreachable feed displays “Updates unavailable. Try again later.” A valid signed build number at or below the installed one displays “Already up to date.”

Build 14 (v1.8.0) replaces the sound bank, adds music and location-specific ambience, and gives Ambience its own control. It keeps the build 13 compatibility ID and wire 13 because collision and gameplay messages are unchanged.

Build 15 (v1.9.0) gives Ibrahim and Omer new character models and equipment. It keeps wire 13 and the build 13 compatibility ID. Controls, collision and combat rules are unchanged.

Build 16 (v1.10.0) updates both characters, both arenas and their day and night lobby cards in Street Ink. Character dialogue and the Voice slider are gone. Gameplay effects, music and ambience remain. The maps keep the same routes, collision, wire 13 and build 13 compatibility ID.

Build 17 (v1.11.0) renames the game to Unread. On first launch it copies the old profile’s display, audio and control preferences. The menus, lobby, lineup, HUD and reticles have new artwork and controls. Empty weapons reload automatically. Omer’s bucket reaches 4.5 m and Hot Sauce leaves a 1.7 m wide trail. Wire 13 is unchanged. Everyone in the match needs build 17 for the new combat rules.

Build 18 (v1.11.1) sharpens character edges and lettering, adds compact character-colored health, ability and ammo bars, and shows the live scoreboard only while Tab is held. Build 17 and 18 players can share a match. Combat rules, wire 13 and the compatibility ID are unchanged.

Build 19 (v1.11.2) gives characters a two-row picker, moves View Kit to the Ready lineup and renders the lineup and kit preview at the window’s resolution or higher. Reload progress follows the right edge of the crosshair. Builds 17 through 19 can play together. Combat rules, wire 13 and the compatibility ID are unchanged.

Build 20 (v1.11.3) skips the arena behind opaque menus, reduces map construction and shadow work, and reuses Omer’s visual effects. Builds 17 through 20 can play together. Wire 13, collision, combat rules and the compatibility ID stay the same.

Build 21 (v1.12.0) adds Weezly’s model, Heartbreaker, In Stride, High Beam, high-top kick and Love Letter. Wire 14 carries flash exposure, charge and scattergun effects. Hosts and guests must both update to build 21.

Build 22 (v1.13.0) replaces Weezly’s weapon and abilities with the sticky pouch kit. Wire 15 carries the throw, attachment, pop and can events and removes the flash and pellet data. Everyone in a match needs build 22. The Windows updater and signing key are unchanged.

Build 23 (v1.14.0) adds Akeel’s card kit, clearer footsteps for Weezly, new hit and elimination sounds and one-life streak medals. Wire 16 carries Akeel’s volleys, guard and Royal Flush. All players in a match need build 23.

Build 24 (v1.15.0) adds Adham, piercing skewers and deployable shutters. Wire 17 synchronizes charged throws, burn state and the shutter controls. Everyone in a lobby must update.

## Prepare approved files privately

Use the owner’s Windows account, PowerShell 7.2 or newer and the Stage 6 Godot 4.8 Standard editor with its matching x64 release template. Run the following from the checkout root. Set `$editor` to the console executable on this machine.

1. Review the changes and increase `BUILD` in `game/updates/windows_update.gd` once per release. The initial Desktop export is build 1. Keep the project name and settings path stable.
2. Export a fresh candidate into the ignored `build/` folder. Keep the Windows preset's embedded game data, public key and replacement script. Check the export log for errors.

   ```powershell
   $editor = 'C:\Tools\Godot-4.8\Godot_v4.8-stable_win64_console.exe'
   New-Item -ItemType Directory -Force -Path build | Out-Null
   & $editor --headless --path game --export-release 'Windows x64' '../build/Unread-Windows-x64.exe'
   if ($LASTEXITCODE -ne 0) { throw 'Windows export failed' }
   .\tools\Test-WindowsUpdate.ps1 -GodotConsole $editor
   & '.\build\Unread-Windows-x64.exe'
   ```

3. Play-check that exact EXE. Close the game. From the same source revision, sign only the approved export with `./tools/Sign-WindowsUpdate.ps1`. Check its printed SHA-256 against `Get-FileHash ./build/Unread-Windows-x64.exe`. Keep the EXE and the resulting `Unread-Windows-x64.txt` together in private storage. The tools create local files only.
4. For private first installs, give testers the approved EXE as `Unread.exe` with the controls, Godot license and third-party notices. Keep the last working private copy available. A private release remains inaccessible to the anonymous updater.

The original signing key is **10 Unread Stable Windows x64**, a non-exportable RSA-3072 signing key in the owner’s Windows user CNG store. The signer checks it against `game/updates/public.txt`. Preserve that Windows account and key. If the key is lost, distribute a fresh trusted build with a new public key privately. Existing copies accept only signatures from their pinned key. Keep signing material, tokens and test profiles outside the game and Git.

## Publish an approved update

Ibrahim approves each publication. Create a draft release at the tested commit in `ibrahem0alhaj/gonorrhea`. Attach **Unread-Windows-x64.exe**, **Unread-Windows-x64.txt** and the third-party notices, including the [Port Said material credits](PORT_NOOR_MATERIALS.txt), [Fakeeh material credits](../source/maps/FAKEEH.md), [movement recording credits](MOVEMENT_AUDIO.txt), [Weezly’s recording credits](WEEZLY_AUDIO.txt), [Akeel’s recording credits](AKEEL_AUDIO.txt), [Adham’s recording credits](ADHAM_AUDIO.txt), [hit and elimination credits](CONFIRM_AUDIO.txt), [Aref Ruqaa license](../game/maps/lettering/OFL.txt) and [Tajawal license](../game/maps/lettering/tajawal/OFL.txt). Verify the filenames and SHA-256 values, then publish as the [latest stable release](https://docs.github.com/en/rest/releases/releases#get-the-latest-release). Keep both update assets together. To support build 16 and earlier, also upload identical copies under the two legacy asset names `10-Unread-Windows-x64.exe` and `10-Unread-Windows-x64.txt`. Keep the signed product identifier and signing key unchanged. The game uses [GitHub’s latest asset links](https://docs.github.com/en/repositories/releasing-projects-on-github/linking-to-releases) with those exact names. A host cannot select a source. A release changing between downloads fails verification if the files differ.

The descriptor has five ASCII lines. The first four are `10-unread/windows-x64/stable`, the increasing build integer, EXE byte count and lowercase SHA-256. The last is the Base64 RSA PKCS#1 v1.5 signature over the first four lines joined with LF, hashed with SHA-256. [Godot Crypto](https://docs.godotengine.org/en/stable/classes/class_crypto.html#class-crypto-method-verify) checks the signature before download. The game caps the descriptor at 2 KiB and the EXE at 512 MiB, checks space and stages a uniquely named file beside the running game.

After verifying size and hash, the game starts a short-lived Windows PowerShell process and exits once the helper is waiting. The helper uses [File.Replace](https://learn.microsoft.com/en-us/dotnet/api/system.io.file.replace) with a same-directory backup, checks the installed bytes again and starts the new game. It keeps the backup until the expected build renders the menu. A failed start, wrong build or missing receipt after 45 seconds triggers automatic restoration and restart. If replacement is blocked before handoff the current game stays open.

## Focused check

`Test-WindowsUpdate.ps1` uses disposable exported copies, a separate settings profile, a loopback HTTP server and a temporary signing key. It exercises missing, current and older releases, wrong signer, interrupted transfer, tampering, incorrect build, failed launch and successful restart with measured progress. It checks the installed hash and stored reduced-shake setting. After publishing, check Update in an older copy and confirm the relaunched game matches the signed hash.
