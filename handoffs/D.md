# D · Arena, modes & interface
- D6 pending on `codex/d6-interface`, base `2b2eb51`. Candidate `c7d4fc3` matched READY.txt SHA256 and launched as the packaged EXE in Forward+ on this Windows PC.
- Corrected A6 pair passed both roles on UDP 17551 using the exported PCK. Two scored rounds, result card and Play again passed, with a fresh countdown and reset score, history, HP and ammo.
- Rendered production PCK passed the English join, ready/start, Escape, host loss, reconnect, leave and Settings checks on UDP 7000. Arabic shaping was inspected at 720p using a sample sent to the production caption API.
- Review record is `source/ui/D6_CANDIDATE_REVIEW.md`. Local captures and script are under `local/d6-ui`. The source controls card clarifies Escape and contested scoring.
- Pending: clean Windows install, full release EXE multiplayer UI, queue exit in the candidate, and a gameplay event wired to the caption API. Human/WAN checks remain deferred.
