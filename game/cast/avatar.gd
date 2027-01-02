extends Node3D
## Visual consumer. The caller routes validated events to their source or target avatar.

const CEL_MATERIAL := preload("res://cast/mannequin_material.tres")
const Bucket := preload("res://cast/omar_gear.gd")
const OMER := preload("res://cast/omar.glb")
const Gear := preload("res://cast/ibrahim_gear.gd")
const HERO := preload("res://cast/ibrahim.glb")
const Weezly := preload("res://cast/weezly_gear.gd")
const RUNNER := preload("res://cast/weezly.glb")
const Dealer := preload("res://cast/akeel_gear.gd")
const AKEEL := preload("res://cast/akeel.glb")
const Cook := preload("res://cast/adham_gear.gd")
const ADHAM := preload("res://cast/adham.glb")
const SKINS := {&"adham": ADHAM, &"ibrahim": HERO, &"omar": OMER, &"weezly": RUNNER, &"akeel": AKEEL}
const Ink := preload("res://cast/ink_material.gd")
const CLIPS := preload("res://cast/mannequin_animations.gd")
const AIM := preload("res://cast/mannequin_aim.gd")
const CUE := preload("res://fx/avatar_cue.gd")
const MIX := preload("res://fx/game_mix.gd")
const Bank := MIX.Bank
const SHOVE := Bank.SFX[&"shove"]
const RUSH := Bank.SFX[&"rush"]
const FOAM := [
    Bank.SFX[&"foam1"], Bank.SFX[&"foam2"],
    Bank.SFX[&"foam3"],
]
const SOCKETS := {
    "HandR": ["HandR", Vector3(0.011, -0.045, -0.002)],
    "HandL": ["HandL", Vector3(-0.011, -0.045, -0.002)],
    "Back": ["Chest", Vector3(0.0, 0.035, 0.14)],
    "Head": ["Head", Vector3(0.0, 0.28, 0.0)],
}
const TEAM_TINTS := [Color("#f27a45"), Color("#39b9e4")]
const LOCOMOTION_BLEND := 0.12

static var _library: AnimationLibrary

@export var impact_audio: AudioStream
@export var dash_audio: AudioStream
@export var shield_audio: AudioStream

@onready var skeleton: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]
@onready var _meshes := find_children("*", "MeshInstance3D", true, false)
@onready var _player := $AnimationPlayer as AnimationPlayer
@onready var _effects := $Cues as Node3D
var _aim: SkeletonModifier3D
var _kit: StringName
var _looks: Node3D
var _base_mesh: Mesh
var _team := -1
var _muted := false
var _shot := 0
var _next_impact := 0
var _audio := preload("res://fx/motion_audio.gd").new()
var _locomotion: StringName = &"idle"
var _run_rate := 1.0
var _action := false
var _grounded := true

func _ready() -> void:
    _audio.name = "MotionAudio"
    add_child(_audio)
    _base_mesh = _meshes[0].mesh
    for mesh: MeshInstance3D in _meshes:
        mesh.material_override = CEL_MATERIAL
    _apply_team()
    for socket_name: String in SOCKETS:
        var data: Array = SOCKETS[socket_name]
        var attachment := BoneAttachment3D.new()
        attachment.name = socket_name + "Attachment"
        attachment.bone_name = data[0]
        skeleton.add_child(attachment)
        var socket := Marker3D.new()
        socket.name = socket_name
        socket.position = data[1]
        attachment.add_child(socket)
    if _library == null:
        var hip_rest := skeleton.get_bone_rest(skeleton.find_bone("Hips")).origin
        _library = CLIPS.build(get_path_to(skeleton), hip_rest)
    _player.add_animation_library(&"", _library)
    _player.animation_finished.connect(_on_animation_finished)
    _aim = AIM.new()
    skeleton.add_child(_aim)
    _apply_look()

func get_socket(socket_name: StringName) -> Marker3D:
    if not SOCKETS.has(String(socket_name)):
        return null
    return skeleton.get_node(NodePath("%sAttachment/%s" % [socket_name, socket_name])) as Marker3D

func set_local_player(value: bool) -> void:
    _audio.local_player = value

func configure(kit_id: StringName, team: int) -> void:
    var changed := _kit != kit_id
    _kit = kit_id
    _team = team
    if is_node_ready():
        _apply_team()
        if changed:
            _apply_look()

func _apply_look() -> void:
    _audio.reset()
    _next_impact = 0
    _aim.keyboard = false
    _aim.dual_grip = false
    # Match the top of Ibrahim’s quiff without changing pawn collision or eye height.
    $Mannequin.scale = Vector3.ONE * (1.874 / 1.769 if _kit == &"weezly" else 1.)
    if _aim.heavy or _aim.broad:
        for bone in ["ShoulderL", "ShoulderR", "ThighL", "ThighR"]:
            var joint := skeleton.find_bone(bone)
            skeleton.set_bone_pose_position(joint, skeleton.get_bone_rest(joint).origin)
    _aim.heavy = false
    _aim.broad = false
    if _looks != null:
        # Socket-mounted parts belong to the same look even when parented to the rig.
        for socket_name: String in SOCKETS:
            for part in get_socket(socket_name).get_children():
                if part.has_meta(&"duel_look"):
                    part.queue_free()
        _looks.queue_free()
        _looks = null
    var body := _meshes[0] as MeshInstance3D
    if _kit in SKINS:
        # The identical joint order and bind pose let us reuse the live rig and all clips.
        var template: Node = SKINS[_kit].instantiate()
        body.mesh = template.find_children("*", "MeshInstance3D", true, false)[0].mesh
        template.free()
        body.material_override = Ink.new(_kit)
    else:
        body.mesh = _base_mesh
        body.material_override = CEL_MATERIAL
    _apply_team()
    match _kit:
        &"ibrahim": _looks = Gear.new()
        &"omar": _looks = Bucket.new()
        &"weezly": _looks = Weezly.new()
        &"akeel": _looks = Dealer.new()
        &"adham": _looks = Cook.new()
        &"meshari": _looks = preload("res://cast/duel_looks.gd").new()
        _: return
    add_child(_looks)
    _looks.build(_kit, self)

func set_motion(speed: float, grounded: bool, aim_pitch: float,
        gait := PawnState.Gait.RUN, local_velocity := Vector3.ZERO,
        floor_up := Vector3.UP) -> void:
    _aim.pitch = clampf(aim_pitch, -0.6, 0.6)
    _aim.sliding = gait == PawnState.Gait.SLIDE
    _aim.floor_up = floor_up if floor_up.y > .7 else Vector3.UP
    if grounded and not _grounded and not _aim.sliding:
        _aim.land()
    _grounded = grounded
    _aim.heavy_speed = speed
    _audio.motion(grounded, gait, speed, local_velocity.y)
    var moving := speed > .35
    var backwards := moving and local_velocity.z > speed * .5
    _aim.turn = 0.
    if moving:
        var forward := local_velocity if not backwards else -local_velocity
        _aim.turn = clampf(atan2(-forward.x, -forward.z), -1.32, 1.32)
    _run_rate = 1.
    if _aim.sliding:
        _locomotion = &"idle"  # The low pose is layered over actions by the rig.
    elif not grounded:
        _locomotion = &"jump"
    elif not moving:
        _locomotion = &"idle"
    elif gait == PawnState.Gait.WALK:
        _locomotion = &"walk"
        _run_rate = clampf(speed / 2.86, .65, 1.4)
    elif gait == PawnState.Gait.SPRINT:
        _locomotion = &"sprint"
        _run_rate = clampf(speed / 8.9, .82, 1.4)
    else:
        _locomotion = &"run"
        _run_rate = clampf(speed / 5.5, .65, 1.65)
    if backwards and _locomotion in [&"walk", &"run", &"sprint"]:
        _run_rate *= -1.
    if not _action:
        _play_locomotion()


func _process(delta: float) -> void:
    _aim.advance_pose(delta, _action)
    if _looks is Gear or _looks is Bucket or _looks is Weezly or _looks is Dealer or _looks is Cook:
        _looks.animate(delta)


func play_event(event: GameEvent, tagged: Node3D = null) -> void:
    if _looks is Weezly:
        _looks.react(event, tagged)
    elif _looks is Gear or _looks is Bucket or _looks is Dealer or _looks is Cook:
        _looks.react(event)
    match event.kind:
        &"fire", &"melee":
            if not (_looks is Weezly or _looks is Dealer or _looks is Cook):
                _play_action(event.kind)
            if not _muted and _kit not in SKINS:
                var shot := event.kind == &"fire"
                if shot:
                    _shot = (_shot + randi_range(1, FOAM.size() - 1)) % FOAM.size()
                MIX.one_shot(_effects, FOAM[_shot] if shot else SHOVE, global_position + Vector3.UP,
                    -3. if shot else -6., _audio.local_player, 36. if shot else 18.)
        &"hit":
            _play_action(&"hit")
            # Preserve every flash, but do not stack a second click on each beam tick.
            var now := Time.get_ticks_msec()
            var audible := now >= _next_impact
            if audible:
                _next_impact = now + 215
            _play_cue(&"impact", impact_audio if audible else null, event.position)
        &"dash":
            if not (_looks is Gear or _looks is Dealer or _looks is Cook):
                var stream := RUSH if _kit == &"omar" else dash_audio
                if _looks is Weezly:
                    stream = Bank.SFX[&"restock"]
                _play_cue(&"dash", stream, global_position)
        &"charge_tell":
            if _kit == &"meshari":
                _play_cue(&"charge_tell", null, global_position)
        &"shield":
            _play_cue(&"shield", shield_audio, to_global(Vector3.UP * 1.02))

func set_cues_muted(muted: bool) -> void:
    _muted = muted
    _audio.muted = muted
    if muted:
        _audio.reset()
    if _looks is Gear:
        _looks.effects.muted = muted
    elif muted and (_looks is Weezly or _looks is Dealer or _looks is Cook):
        _looks.stop_sounds()
    for cue in _effects.get_children():
        if muted and cue is AudioStreamPlayer3D:
            cue.queue_free()
        elif cue.has_method("set_muted"):
            cue.set_muted(muted)

func _apply_team() -> void:
    var tint: Color = TEAM_TINTS[_team] if _team >= 0 and _team < TEAM_TINTS.size() else Color.TRANSPARENT
    for mesh: MeshInstance3D in _meshes:
        mesh.set_instance_shader_parameter(&"team_tint", tint)

func _play_locomotion() -> void:
    if _player.current_animation != _locomotion:
        var steps := [&"walk", &"run", &"sprint"]
        var keep_phase := _player.current_animation in steps and _locomotion in steps
        var phase := _player.current_animation_position / _player.current_animation_length if keep_phase else 0.
        _player.play(_locomotion, .075 if _locomotion == &"jump" else LOCOMOTION_BLEND)
        if keep_phase:
            _player.seek(phase * _player.current_animation_length)
    _player.speed_scale = _run_rate

func _play_action(key: StringName) -> void:
    _action = true
    _player.speed_scale = 1.0
    if _player.current_animation == key:
        _player.seek(0.0, true)
    else:
        _player.play(key, 0.035)

func _on_animation_finished(_key: StringName) -> void:
    _action = false
    _play_locomotion()

func _play_cue(kind: StringName, stream: AudioStream, origin: Vector3) -> void:
    var old := _effects.get_node_or_null(NodePath(kind))
    if old != null:
        _effects.remove_child(old)
        old.queue_free()
    var cue := CUE.new()
    cue.name = kind
    cue.top_level = kind != &"shield"
    _effects.add_child(cue)
    cue.global_transform = Transform3D(global_basis.orthonormalized(), origin)
    cue.play(kind, stream, _muted, _audio.local_player)


func preview_royal(spot: Vector3, normal: Vector3) -> void:
    if _looks is Dealer:
        if spot.is_finite():
            _looks._fx.preview(spot, normal)
        else:
            _looks._fx.end_preview()


func sync_presentation(state: PawnState, live: bool) -> void:
    _audio.sync(state, live)
    sync_router(state, live)


func sync_router(state: PawnState, live: bool) -> void:
    if _looks is Gear or _looks is Bucket or _looks is Weezly or _looks is Dealer or _looks is Cook:
        _looks.sync(state,live)
