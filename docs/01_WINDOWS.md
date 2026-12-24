# Get the four development PCs ready

**Only the four builders need developer tools.** Everyone else will receive a Windows build when it exists. The planning folder has no game executable and no Godot project yet.

## Why Godot 4.8 Standard

Use the exact same 64-bit standard editor, GDScript and Forward+ renderer for the first prototype. A small arena can use simple lighting, a shared rig and crisp team colors. Godot's text scenes and scripts make small changes reviewable. I can run the editor, tests and exports from the command line on the PC that has granted access. That makes four separate AI-assisted workspaces practical. The risk to test first is online input and knockback under latency. Faster graphics hardware cannot solve that. [Godot download](https://godotengine.org/download/archive/4.8-stable/) · [Command line](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html) · [Renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)

Ibrahim's check on 24 Dec 2026 found Windows 11 Pro x64, i7-12700K, RTX 4080, about 32 GB RAM, Git 2.56.1, Git LFS 3.8.1 and Audacity 3.2.3. A temporary portable Godot 4.8 standard editor reported version 4.8.stable.official.6b1d9928d. Its archive checksum matched the official release and Windows reported a valid signature. This was a version check only. The team still needs to test rendering and gameplay on actual PCs.

## Why I chose this over Unreal

Your hardware fits either route. Unreal's strongest advantage here is its character movement component with built-in network prediction and correction. Godot gives these four coding chats a text-first project they can inspect and test in small pieces. We need to implement and measure network responsiveness ourselves. Use the RTX cards for fast iteration, a clean toon material, light and shadow tests and multi-instance runs. Keep heavy effects optional. Forward+ gives us a normal buffer for a controlled outline pass if the character silhouettes need it. [Unreal hardware](https://dev.epicgames.com/documentation/en-us/unreal-engine/hardware-and-software-specifications-for-unreal-engine) · [Unreal networked movement](https://dev.epicgames.com/documentation/en-us/unreal-engine/understanding-networked-movement-in-the-character-movement-component-for-unreal-engine) · [Godot toon shading](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html)

**Early decision test.** At the first two-home duel, check if the client can strafe, aim, dash into a wall and receive a shove without repeated snaps or duplicate hits. Try local prediction and a bounded correction if needed. Before commissioning all ten looks, reconsider Unreal only if a focused repair still leaves unacceptable client movement. A bad internet route or a single slow shader calls for a targeted fix first.

## Install in this order

1. **All four** sign in to their own GitHub account and their own coding workspace. Use a local Codex project on the computer where you want file edits. A chat with only text access can review a diff or suggest files, but cannot run the other person's PC. Keep credentials, cookies, 2FA and screen access private.
2. **All four** get [Git for Windows x64](https://git-scm.com/install/windows) if `git --version` fails. Connect GitHub to each coding workspace with access to the game repository. For the command-line fallback, install [GitHub CLI](https://cli.github.com/) and sign in privately with `gh auth login`. GitHub Desktop remains optional. Run `git lfs version` before choosing LFS for large binaries. Skip large source assets until storage is agreed.
3. **All four** get [Godot 4.8 stable for Windows](https://godotengine.org/download/archive/4.8-stable/), Standard x86_64. Extract the ZIP to a stable tools directory outside the repository, for example `C:\Tools\Godot-4.8\`. Keep the editor and its console companion together. No extra .NET SDK, compiler, Unity Hub or Visual Studio setup is needed for this plan. On Ibrahim's original machine the verified extracted pair is also in this session's `work\engine\` directory, outside the pack. Reuse it or copy the two executables to your tools directory.
4. **The build owner** installs the matching 4.8 stable Standard export templates before making the first Windows ZIP. In Godot use Editor → Manage Export Templates, or download the Standard templates from the same archive and install the file. The desktop editor alone is enough for the first local test. [Export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html) · [Windows builds](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html)
5. **Account C** starts with a single human mannequin. For custom models use [Blender 4.5 LTS](https://www.blender.org/releases/4-5/) and optionally [Krita](https://krita.org/en/download/) for painted details. Export glTF 2.0 binary (`.glb`) so teammates can open the game without Blender. [Godot 3D import](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html)
6. **Account C** can use [Audacity](https://www.audacityteam.org/download/windows/) to trim and balance original recordings. Start with captions and a cue list. No recording, paid pack, or audio plugin is needed for the first movement test.
7. **Players** wait for a Windows x64 game ZIP. The final player launcher updates from approved public GitHub Releases when enabled. For across-home testing, the group can agree on a private networking tool later. See [Online play](04_ONLINE.md).

### Check your installation

Open PowerShell and adjust the quoted path to the folder you chose. These checks only report versions.

```powershell
git --version
git lfs version
& 'C:\Tools\Godot-4.8\Godot_v4.8-stable_win64_console.exe' --headless --version
```

If the last command cannot find the file, locate the extracted `_console.exe` and use its full path. If the version differs from 4.8 stable, agree on one version before opening scenes. Check that your editor opens the project list. Import `game/project.godot` only after task A0 creates it. A successful clean import plus F5 is the first real project check.

## Repo setup

Use [the private game repository](https://github.com/ibrahem0alhaj/gonorrhea) on main. This planning pack belongs at the root. Keep game assets private to the group. Keep Ibrahim as owner and [invite the other three accounts](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/inviting-collaborators-to-a-personal-repository) with write access. [GitHub account requirements](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service#3-account-requirements) permit one person per login. Each opens a separate clone in their own local Codex app, signed in as themselves. The GitHub connector needs access to the selected repo. Git push must work in that clone. GitHub CLI is optional when the connector can create and verify PRs.

The launch order is A0 first, then B0, C0 and D0 in parallel after A0 merges. Each coding chat takes responsibility for testing, committing, pushing and opening its PR at task completion. Ibrahim handles review and the final merge. Read [the submission contract](05_PULL_REQUESTS.md) for how retries and blocked work behave.

The supplied exclusions cover Godot caches. Keep source .uid and import settings alongside assets. Keep .godot/ and generated translation caches out. [Godot version control](https://docs.godotengine.org/en/stable/tutorials/best_practices/version_control_systems.html)

## What the humans still do

Pick the creative direction, sign in privately, authorize the selected project and approve local prompts when needed. Four separate accounts cannot share this chat's access to Ibrahim's PC. The artist chat can generate Blender scripts, run Blender locally, inspect renders and export a GLB. The other chats can edit, test and package from their own clones. Friends need to actually connect from their homes, try the build and say which jokes land. If a local tool is missing, the chat should describe the smallest unblock and continue independent work.
