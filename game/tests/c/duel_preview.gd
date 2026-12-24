extends Node3D
## Isolated C1 fixture. Keys inject visual events and motion only.

const AVATAR := preload("res://cast/avatar.tscn")
const KEYS := {
    KEY_1: &"fire", KEY_2: &"melee", KEY_3: &"hit", KEY_4: &"dash", KEY_5: &"shield",
}

var _avatars: Array[Node3D] = []
var _running := false
var _muted := true
@onready var _status := $Overlay/Legend as RichTextLabel

func _ready() -> void:
    for team in range(2):
        var avatar := AVATAR.instantiate() as Node3D
        avatar.position.x = 0.74 if team == 0 else -0.74
        avatar.rotation.y = -0.45 if team == 0 else 0.35
        avatar.configure(&"", team)
        add_child(avatar)
        avatar.set_cues_muted(_muted)
        _avatars.append(avatar)
    _set_running(false)
    var args := OS.get_cmdline_user_args()
    if args.size() == 2 and args[0] == "--capture-dir":
        await _capture(args[1])

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_SPACE:
            _set_running(not _running)
        elif event.keycode == KEY_M:
            _muted = not _muted
            for avatar in _avatars:
                avatar.set_cues_muted(_muted)
            _set_status()
        elif KEYS.has(event.keycode):
            _emit(KEYS[event.keycode])

func _set_running(running: bool) -> void:
    _running = running
    for avatar in _avatars:
        avatar.set_motion(5.5 if running else 0.0, true, 0.0)
    _set_status()

func _emit(kind: StringName) -> void:
    for avatar in _avatars:
        var event := GameEvent.new()
        event.kind = kind
        event.position = avatar.to_global(Vector3(0.08, 1.15, -0.20))
        avatar.play_event(event)
    _set_status("Knockback / impact" if kind == &"hit" else String(kind).capitalize())

func _set_status(action: String = "") -> void:
    var motion := "Run" if _running else "Idle"
    var audio := "Muted" if _muted else "Sound on"
    _status.text = "%s     •     %s%s" % [motion, audio, "     •     " + action if not action.is_empty() else ""]

func _capture(directory: String) -> void:
    _set_running(true)
    await get_tree().create_timer(0.20).timeout
    await _save_frame(directory, &"run")
    for kind: StringName in [&"fire", &"melee", &"hit", &"dash", &"shield"]:
        _emit(kind)
        await get_tree().create_timer(0.13 if kind == &"melee" else 0.075).timeout
        await _save_frame(directory, kind)
        await get_tree().create_timer(0.55).timeout
    get_tree().quit()

func _save_frame(directory: String, key: StringName) -> void:
    await RenderingServer.frame_post_draw
    var result := get_viewport().get_texture().get_image().save_png(directory.path_join("c1-%s.png" % key))
    if result != OK:
        get_tree().quit(result)
