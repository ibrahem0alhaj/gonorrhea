# C · Cartoon cast, effects & sound
- Task C0 complete on branch codex/c0-mannequin, base c28c080 (A0 + B0 merged).
- Original 1.788 m, foot-rooted, -Z facing mannequin with 20-joint skinned GLB, cel material and simple face in game/cast/.
- Instantiate res://cast/avatar.tscn. get_socket(name) returns a bone-following Marker3D for HandR, HandL, Back or Head.
- Rebuild with python source/cast/build_mannequin.py (standard library. Blender not available on PATH or standard install paths).
- Check: deterministic GLB SHA256 5bf173b16de8ca1fdb0a04320793e80bdb74c7302c985980011409a58bf84793.
- Godot 4.8 smoke (res://tests/c/mannequin_smoke.gd) passed 13 checks for scale, skin, sockets, bend and restore.
- Forward+ front and rear preview of rest/diagnostic bend inspected. Silhouette, face and two-tone shading read clearly.
- Review: run res://tests/c/mannequin_preview.tscn. Space toggles bend, R turns view, S toggles socket dots.
- Blockers: none for C0. C1 owns motion/event animation and cues. Integration with B/A and ten-player performance remain unverified.
