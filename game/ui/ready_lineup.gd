extends Control
## One transparent 3D stage for all occupied slots. This is a visual copy of
## the host's lineup. No lobby actor touches physics, team state or game audio.

signal kit_requested(slot: int)

const Surface := preload("res://ui/character_surface.gd")
const UI := preload("res://ui/match_theme.gd")
const Info := preload("res://ui/roster.gd")
const Symbol := preload("res://ui/symbols.gd")
const Combat := preload("res://combat/combat_rules.gd")
const AVATAR := preload("res://cast/avatar.tscn")
const BACKDROP := preload("res://ui/ready_backdrop.gdshader")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const STAGE := Vector2(1280,540)
const FEET := 386.

var actors: Dictionary[int, Node3D] = {}
var _photo := TextureRect.new()
var _scene := SubViewport.new()
var _surface: Surface
var _camera := Camera3D.new()
var kit_buttons: Dictionary[int, Button] = {}
var _floor := Control.new()
var _labels := Control.new()
var _entries: Array = []
var _snapshot: Dictionary
var _you := -1
var _spacing := 320.
var _height := 320.


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_photo.material = ShaderMaterial.new()
	_photo.material.shader = BACKDROP
	_layer(_photo)
	_layer(_floor)
	_floor.draw.connect(_draw_platforms)
	_scene.own_world_3d = true
	_scene.transparent_bg = true
	_scene.msaa_3d = Viewport.MSAA_4X
	_scene.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_scene)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff6fe")
	env.ambient_light_energy = .52
	_camera.environment = env
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.position = Vector3(0,0,-6)
	_camera.rotation.y = PI
	_scene.add_child(_camera)
	for i in 2:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-35,145,0) if i==0 else Vector3(-18,-46,0)
		light.light_color = Color("ffe0b9") if i==0 else Color("74fff2")
		light.light_energy = 1.08 if i==0 else .76
		_scene.add_child(light)
	_surface = Surface.new(_scene)
	add_child(_surface)
	_layer(_labels)
	_labels.draw.connect(_draw_tags)


func _layer(layer: Control) -> void:
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	if layer is TextureRect:
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.texture_filter = TEXTURE_FILTER_LINEAR
	UI.place(self,layer,Rect2(Vector2.ZERO,STAGE))


func fit() -> void:
	_surface.fit()


func present(players: Dictionary, local_slot: int, photo: Texture2D) -> void:
	_photo.texture = photo
	if _snapshot == players and _you == local_slot:
		return
	_you = local_slot
	_snapshot = players.duplicate(true)
	_entries.clear()
	for slot in actors.keys():
		if not players.has(slot):
			actors[slot].queue_free()
			actors.erase(slot)
			kit_buttons[slot].hide()
			kit_buttons[slot].queue_free()
			kit_buttons.erase(slot)
	var order := players.keys()
	order.sort()
	if players.size()>1 and players[local_slot].team >= 0:
		order.sort_custom(func(a: int,b: int):
			return a < b if players[a].team == players[b].team else players[a].team < players[b].team)
	_spacing = minf(346.,1216./float(players.size()))
	_height = minf(310.,_spacing*1.39)
	# The camera keeps its vertical size. Narrowing its frame simply omits the
	# transparent margins of a small party, leaving actors in the same places.
	var width := minf(STAGE.x, _spacing * players.size() + 24.)
	_surface.frame(Rect2((STAGE.x-width)*.5,0,width,STAGE.y))
	var px := _height/1.85
	_camera.size = STAGE.y/px
	for i in order.size():
		var slot: int = order[i]
		var person: Dictionary = players[slot]
		var kit: StringName = person.kit
		var pos := (i-(order.size()-1)*.5)*_spacing
		var offset := pow(absf(pos)/600.,2.)*29.
		var foot := Vector2(640.+pos,FEET-offset)
		var team: int = person.team if players.size()>1 else -1
		var color := UI.team_color(team) if team >= 0 else UI.AQUA
		var hero := kit in [&"ibrahim",&"omar",&"weezly",&"akeel",&"adham"]
		if not actors.has(slot):
			var model := AVATAR.instantiate()
			model.configure(kit,-1)
			_scene.add_child(model)
			model.set_cues_muted(true)
			model.set_motion(0.,true,0.)
			var motion: AnimationPlayer = model.get_node("AnimationPlayer")
			motion.seek(slot*.19,true)
			actors[slot] = model
			var inspect := UI.button(self,Rect2(),"VIEW KIT",UI.CARD,16)
			inspect.pressed.connect(kit_requested.emit.bind(slot))
			kit_buttons[slot] = inspect
		var button := kit_buttons[slot]
		var button_width := minf(135.,_spacing-18.)
		button.size = Vector2(button_width,34)
		button.position = foot + Vector2(-button_width*.5,103.)
		button.visible = kit in Info.CAST
		button.accessibility_name = "View %s’s kit" % Info.name_for(kit)
		var actor = actors[slot]
		actor.configure(kit,-1)
		actor.position = Vector3(-pos/px,(STAGE.y*.5-foot.y)/px,offset/px)
		actor.rotation.y = signf(-pos)*.23 if absf(pos)>1. else .25
		if not hero:
			var hue: Color = Info.CAST[kit][3] if kit in Info.CAST else UI.DIM
			for body in actor.find_children("*","MeshInstance3D",true,false):
				body.set_instance_shader_parameter(&"team_tint",hue)
		var state := PawnState.new()
		state.kit = kit
		state.ammo = Combat.capacity(kit)
		state.cooldowns[&"battery"] = 100.
		actor.sync_presentation(state,false)
		_entries.append({"point":foot,"slot":slot,"person":person,"color":color})
	_floor.queue_redraw()
	_labels.queue_redraw()


func _draw_platforms() -> void:
	var c := _floor
	var radius := minf(_spacing*.45,134.)
	for entry in _entries:
		var p: Vector2 = entry.point
		var color: Color = entry.color
		var local: bool = entry.slot == _you
		var shine := UI.GOLD if local else color
		# Elliptical light pools and a contact shadow ground each animated rig.
		c.draw_set_transform(p,0.,Vector2(1.,.17))
		c.draw_circle(Vector2(0,17),radius+2.,Color("080924c9"),true,-1.,true)
		c.draw_circle(Vector2.ZERO,radius,UI.INK,true,-1.,true)
		c.draw_circle(Vector2.ZERO,radius-2.,Color(shine,.34 if local else .22),true,-1.,true)
		c.draw_arc(Vector2.ZERO,radius,0.,TAU,72,shine,3.,true)
		c.draw_arc(Vector2.ZERO,radius*.88,.23,PI-.23,44,shine,4.,true)
		c.draw_circle(Vector2.ZERO,radius*.64,Color("070822a1"),true,-1.,true)
		c.draw_set_transform(Vector2.ZERO)


func _draw_tags() -> void:
	var c := _labels
	var small := _spacing<175.
	var compact := _spacing < 230.
	var name_width := minf(244.,_spacing-8.)
	var tag_width := 101. if small else 127.
	var tag_h := 29. if small else 35.
	for entry in _entries:
		var p: Vector2 = entry.point
		var person: Dictionary = entry.person
		var local: bool = entry.slot == _you
		var badge := UI.AQUA if person.ready else UI.GOLD
		var status := "READY" if person.ready else "PICKING"
		var y := p.y - _height - 51.
		var box := Rect2(p.x-tag_width*.5,y,tag_width,tag_h)
		UI.slash(c,box.grow(3.),UI.INK,6.)
		UI.slash(c,box,badge,6.)
		c.draw_colored_polygon(PackedVector2Array([Vector2(p.x-8,y+tag_h-1),
				Vector2(p.x+8,y+tag_h-1),Vector2(p.x,y+tag_h+7)]),badge)
		if person.ready:
			Symbol.paint(c,&"ready",Vector2(p.x-tag_width*.28,y+tag_h*.5),16. if small else 21.,UI.INK)
		UI.text(c,status,p.x+(11 if person.ready else 0),y+tag_h*.5-1,17 if small else 21,UI.INK,true,CENTER)
		var banner := Rect2(p.x-name_width*.5,p.y+31,name_width,37 if compact else 41)
		var tint: Color = UI.GOLD if local else entry.color
		UI.slash(c,banner,UI.INK,6.)
		UI.slash(c,Rect2(banner.position,Vector2(name_width-1.,3.)),tint,1.)
		var mark: bool = entry.slot == 0
		var px := 16 if small else 19 if compact else 22
		var name := UI.short_name(person.name,int(name_width-40. if mark else name_width-16.),px)
		var shift := 10. if mark else 0.
		if mark:
			var w := UI.BODY.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			Symbol.paint(c,&"host",Vector2(p.x-w*.5-6.,banner.get_center().y+1.),14 if small else 17,UI.GOLD)
		UI.text(c,name,p.x+shift,banner.get_center().y+1,px,UI.GOLD if local else UI.PAPER,false,CENTER)
		var kit := Info.name_for(person.kit).to_upper() if person.kit else "CHOOSING"
		var title := kit if not local else "YOU  /  " + kit
		var label_size := 14 if small else 17
		if UI.TITLE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,label_size).x > name_width:
			label_size = 12
		UI.text(c,title,p.x,banner.end.y+14,label_size,UI.GOLD if local else UI.DIM,true,CENTER)
