extends MeshInstance3D
## Small, depth-tested strip used by practice and by Omer for injured allies.
const BAR := preload("res://ui/vital_bar.gdshader")


func _init() -> void:
	name = "Vitals"
	visible = false
	position.y = 2.1
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = BAR
	plane.material = mat
	mesh = plane


func present(state: PawnState, ally: bool) -> void:
	var max_hp := GameContract.max_health(state.kit)
	visible = state.hp > 0. and (not ally or state.hp < max_hp)
	if not visible:
		return
	position.y = 1.49 if state.gait == PawnState.Gait.SLIDE else 2.1
	set_instance_shader_parameter("life",clampf(state.hp / max_hp,0.,1.))
	set_instance_shader_parameter("ally",ally)
	set_instance_shader_parameter("marked",state.cooldowns.get(&"pinged",0.) > 0. or state.cooldowns.get(&"outage",0.) > 0.)
