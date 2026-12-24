# Update & Restart · GitHub Releases

**Final design** · Players install a launcher and one approved build initially. Later they open the same shortcut or use Check for updates in the main menu. A small card shows version, size and short notes. One click on **Update & Restart** downloads the latest approved Windows build from public GitHub Releases, verifies it and relaunches. No Git, GitHub login, developer tools or online game host required to update. One friend still hosts the actual matches.

## Publication is Ibrahim’s decision

The project stays private during development. Distribute early test ZIPs privately. Show “Private test build” until the public release channel exists. Never ship a personal token, rely on a hard-to-guess URL for privacy, or open the repository automatically.

**Recommended** · At launch use a public downloads-only repository for approved game builds. This keeps source history and internal planning notes private. A second GitHub repository adds no game server. Public downloads are visible to anyone, including the content packaged inside. Playing together can still be restricted to an invited room.

**Also supported** · If Ibrahim chooses to make the current repository public, audit its files, full history, names, jokes, voice permissions, issues and assets first. A public source repo can expose earlier content. Review this with the friends. Update the private-only PR guard deliberately after that decision. Configure one exact owner and repository for the release feed. Never let a remote game host choose another source.

## Release path

1. **Owner approves a build.** Review and merge PRs, test a versioned Windows export and deliberately publish a stable [GitHub Release](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases). Attach the signed manifest, its signature and a versioned x64 game ZIP with all runtime support files. Keep source ZIPs and drafts out of the feed. An untested commit is never an update.
2. **Check without an account.** A small separate Windows launcher queries the configured public repository's latest stable release over HTTPS. Use GitHub's [latest release API](https://docs.github.com/en/rest/releases/releases#get-the-latest-release) and [asset download URLs](https://docs.github.com/en/rest/releases/assets#get-a-release-asset). Allow GitHub's normal HTTPS asset redirects. Cache checks, back off on rate limits, and offer Retry. Unauthenticated public downloads need no embedded credentials. [GitHub credential safety](https://docs.github.com/en/rest/authentication/keeping-your-api-credentials-secure)
3. **Verify and install.** Compare the signed, increasing build number with the installed one. Show Later, Cancel and real progress. A mismatched client can update or leave the lobby. Never restart mid-match or downgrade to an older host. On reconnect, return to the previous room if it is still available. Never save room secrets in command-line arguments.
4. **Offline behavior.** If GitHub is unavailable or the feed is private, keep the current build and display “Couldn’t check for updates”. Practice and compatible private matches still work. A valid cached release remains playable.

## Safety and recovery

Use a maintained update framework or established signed-metadata library. A signed manifest binds app ID, monotonic build, version, channel, platform, protocol, compressed and extracted size limits, digest and expiration to a tested artifact. Pin the trusted verification key in the original launcher. Keep the signing key off the repo and away from the game. Leave signing and verification to established libraries. A hash from the same untrusted download alone is insufficient. [The Update Framework overview](https://theupdateframework.io/docs/overview/) · [Signature verification library](https://doc.libsodium.org/public-key_cryptography/public-key_signatures)

- Verify metadata before download and package integrity before unpacking. Enforce size and free-space limits. Refuse unexpected paths, links, scripts and executables outside the signed allowlist. Never run shell commands or arbitrary URLs received from a host or feed.
- An independent launcher waits for the game process to exit. Stage the new version in a per-user directory. Activate it with an atomic version switch. Keep the last valid version until the new build reports a successful start. Failure restores the known-good local version. Do not request administrator rights for routine updates.
- Keep a stable launcher version check. If the launcher itself is too old, show instructions for an approved replacement from Ibrahim. Avoid an automatic self-rewrite in v1.
- Cache one verified package per active build. Show real transfer progress. Resume interrupted chunks when practical, verify the entire file again and let users cancel. If the connection drops, keep the working version and offer Retry. Never claim “up to date” when unreachable.

## Acceptance checks for A7–D7

Use two disposable test releases and a Windows player account with neither Git nor GitHub. Verify a current client, one older client, an offline GitHub connection, a host who is offline during update, an obsolete host, a corrupted archive, a wrong signer, partial download, low disk, first-launch failure and preservation of settings. One successful click must land the player at the new menu or back in an available room on the right version. Confirm the exported package contains no private repository or signing credentials. Share evidence across the four PRs. If verification fails, leave automatic installation off and keep the tested ZIP available until repaired.
