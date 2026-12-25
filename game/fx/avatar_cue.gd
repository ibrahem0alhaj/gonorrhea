extends Node3D
## Short, local-only feedback triggered by the avatar's validated event input.

const MIX := preload("res://fx/game_mix.gd")
const CHARGE := MIX.Bank.SFX[&"charge_tell"]
var _gain := -8.
var _ink := StandardMaterial3D.new()
var _voice: AudioStreamPlayer3D

func play(kind: StringName, stream: AudioStream, muted: bool, personal := false) -> void:
    _ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var duration := 0.28
    var expansion := Vector3.ONE * 1.45
    match kind:
        &"impact":
            _impact()
            _gain = -10.
        &"dash":
            _dash()
            _gain = -4.
            duration = 0.32
            expansion = Vector3(1.24, 1.15, 1.75)
        &"charge_tell":
            _charge_tell()
            stream = CHARGE
            duration = 0.35
            expansion = Vector3.ONE
        &"shield":
            _shield()
            duration = 0.48
            expansion = Vector3.ONE * 1.12
    if stream != null:
        _voice = AudioStreamPlayer3D.new()
        _voice.stream = stream
        MIX.position_voice(_voice, 25. if kind == &"dash" else 17., personal)
        _voice.bus = &"Effects"
        if kind in [&"impact", &"dash"]:
            _voice.pitch_scale = MIX.pitch()
            _gain = MIX.gain(_gain)
        add_child(_voice)
        set_muted(muted)
        _voice.play()

    var tween := create_tween().set_parallel()
    tween.tween_property(self, "scale", expansion, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
    tween.tween_property(_ink, "albedo_color:a", 0.0, duration).from(_ink.albedo_color.a)
    tween.chain().tween_callback(hide)
    if _voice and stream.get_length() / _voice.pitch_scale > duration:
        tween.chain().tween_interval(stream.get_length() / _voice.pitch_scale - duration)
    tween.chain().tween_callback(queue_free)

func set_muted(muted: bool) -> void:
    if _voice != null:
        _voice.volume_db = -80.0 if muted else _gain

func _impact() -> void:
    _ink.albedo_color = Color(1.0, 0.64, 0.18, 1.0)
    var ray := BoxMesh.new()
    ray.size = Vector3(0.043, 0.19, 0.043)
    # Two crossing planes keep the radial burst legible from either side.
    for yaw in [0.0, PI / 2.0]:
        var plane := Node3D.new()
        plane.rotation.y = yaw
        add_child(plane)
        for index in 6:
            var angle := TAU * index / 6.0
            var spoke := _shape(ray, Vector3(-sin(angle), cos(angle), 0) * 0.34, plane)
            spoke.rotation.z = angle

func _dash() -> void:
    _ink.albedo_color = Color(0.88, 0.95, 1.0, 0.92)
    var streak := BoxMesh.new()
    streak.size = Vector3(0.045, 0.045, 0.44)
    for side in [-1.0, 1.0]:
        for row in 3:
            var bar := _shape(streak, Vector3(side * (0.27 + row * 0.085),
                0.16 + row * 0.09, 0.22 + row * 0.11), self)
            bar.rotation.y = side * 0.19
            bar.rotation.x = -0.12

func _shield() -> void:
    _ink.albedo_color = Color(0.28, 0.94, 0.72, 0.92)
    var hoop := TorusMesh.new()
    hoop.inner_radius = 0.51
    hoop.outer_radius = 0.55
    hoop.rings = 32
    hoop.ring_segments = 12
    _shape(hoop, Vector3.ZERO, self).rotation.z = PI * 0.2
    _shape(hoop, Vector3.ZERO, self).rotation.x = PI * 0.45

func _shape(mesh: Mesh, offset: Vector3, parent: Node3D) -> MeshInstance3D:
    var shape := MeshInstance3D.new()
    shape.mesh = mesh
    shape.material_override = _ink
    shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    shape.position = offset
    parent.add_child(shape)
    return shape

func _charge_tell() -> void:
    _ink.albedo_color = Color("#ffe45c")
    var lamp := SphereMesh.new()
    lamp.radius = .10
    lamp.height = .20
    var lane := BoxMesh.new()
    lane.size = Vector3(.075, .019, 6.65)
    for side in [-1.0, 1.0]:
        _shape(lamp, Vector3(side * .24, .80, -.35), self)
        _shape(lane, Vector3(side * .34, .025, -3.67), self)
