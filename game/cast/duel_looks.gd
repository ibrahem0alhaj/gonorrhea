extends Node3D
## Rigid accessories follow the shared rig sockets.

const GRAPHITE := Color("#252e39")
const CYAN := Color("#5df4ed")
const YELLOW := Color("#f3cc61")

func build(kit: StringName, avatar: Node3D) -> void:
    match kit:
        &"meshari":
            var back: Marker3D = avatar.get_socket(&"Back")
            var hand: Marker3D = avatar.get_socket(&"HandR")
            _ring(back, Vector3(0, -.027, .13), .22, .15, GRAPHITE, true)
            _ring(hand, Vector3(.04, -.06, -.06), .138, .111, GRAPHITE, true)
            _box(hand, Vector3(.04, -.06, -.06), Vector3(.23, .024, .025), YELLOW)
            _box(avatar.get_socket(&"Head"), Vector3(0, -.025, .02),
                Vector3(.30, .034, .19), GRAPHITE)
            var bumper := _box(self, Vector3(0, .79, -.25), Vector3(.69, .13, .15), GRAPHITE)
            for side in [-1, 1]:
                _box(bumper, Vector3(side * .24, .013, -.079), Vector3(.11, .065, .025), YELLOW)
            _box(bumper, Vector3(0, -.025, -.078), Vector3(.25, .028, .024), YELLOW)

func _box(parent: Node3D, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var box := BoxMesh.new()
    box.size = size
    return _piece(parent, center, box, color)

func _ring(parent: Node3D, center: Vector3, outer: float, inner: float,
        color: Color, upright: bool) -> MeshInstance3D:
    var torus := TorusMesh.new()
    torus.outer_radius = outer
    torus.inner_radius = inner
    torus.rings = 24
    torus.ring_segments = 8
    var piece := _piece(parent, center, torus, color)
    if upright:
        piece.rotation.x = PI / 2.0
    return piece

var _materials: Dictionary[Color, StandardMaterial3D] = {}

func _piece(parent: Node3D, center: Vector3, mesh: Mesh, color: Color) -> MeshInstance3D:
    if not _materials.has(color):
        var ink := StandardMaterial3D.new()
        ink.albedo_color = color
        ink.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
        ink.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
        _materials[color] = ink
    var piece := MeshInstance3D.new()
    piece.set_meta(&"duel_look", true)
    piece.mesh = mesh
    piece.material_override = _materials[color]
    parent.add_child(piece)
    piece.position = center
    return piece
