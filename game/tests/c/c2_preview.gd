extends Node3D

const AVATAR := preload("res://cast/avatar.tscn")
const SCAN := preload("res://fx/personal_scan.gd")
var _avatars: Array[Node3D] = []
var _scan := SCAN.new()
var _rear := false

func _ready() -> void:
    add_child(_scan)
    for i in 4:
        var avatar := AVATAR.instantiate() as Node3D
        avatar.configure(&"ibrahim" if i < 2 else &"meshari", i % 2)
        avatar.position.x = 3.3 - i * 2.2
        avatar.rotation.y = -.35
        add_child(avatar)
        avatar.set_cues_muted(true)
        avatar.set_motion(0.0, true, 0.0)
        _avatars.append(avatar)
        var label := Label3D.new()
        label.text = ("%s  /  Team %d" % ["Ibrahim" if i < 2 else "Meshari", i % 2])
        label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        label.position.y = 2.0
        label.pixel_size = .006
        avatar.add_child(label)
    var args := OS.get_cmdline_user_args()
    if args.size() >= 2 and args[0] == "--capture":
        if args.size() == 3:
            _turn()
        await get_tree().process_frame
        _show_cues()
        await RenderingServer.frame_post_draw
        var result := get_viewport().get_texture().get_image().save_png(args[1])
        get_tree().quit(result)

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_SPACE:
                _show_cues()
            KEY_R:
                _turn()

func _turn() -> void:
    _rear = not _rear
    for avatar in _avatars:
        avatar.rotation.y = PI - .35 if _rear else -.35

func _show_cues() -> void:
    _scan.show_snapshot(_avatars[0].global_position + Vector3(-.54, 0, -.83))
    _scan.show_snapshot(_avatars[1].global_position + Vector3(-.54, 0, -.83))
    for i in range(2, 4):
        var event := GameEvent.new()
        event.kind = &"charge_tell"
        _avatars[i].play_event(event)
