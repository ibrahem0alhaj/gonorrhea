extends SceneTree
## Run with --path game --script ../source/ui/render_crew.gd -- OUTPUT_FOLDER
## Rebuild the two transparent halves of the menu illustration from the live rigs.

const AVATAR := preload("res://cast/avatar.tscn")
const WIDTH := 1400
const HEIGHT := 1680


func _initialize() -> void:
	_render.call_deferred()


func _render() -> void:
	var output := OS.get_cmdline_user_args()[0].path_join("crew.png")
	var page := Image.create_empty(WIDTH * 2, HEIGHT, false, Image.FORMAT_RGBA8)
	var view := SubViewport.new()
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.size = Vector2i(WIDTH, HEIGHT)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.fov = 28.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff6fe")
	env.ambient_light_energy = .54
	camera.environment = env
	view.add_child(camera)
	for i in 2:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-35,145,0) if i == 0 else Vector3(-18,-46,0)
		light.light_color = Color("ffe0b9") if i == 0 else Color("74fff2")
		light.light_energy = 1.08 if i == 0 else .76
		view.add_child(light)
	for i in 2:
		var heavy := i == 1
		var actor := AVATAR.instantiate()
		var state := PawnState.new()
		state.kit = &"omar" if heavy else &"ibrahim"
		state.ammo = 8 if heavy else 50
		state.cooldowns.battery = 100.
		actor.configure(state.kit, -1)
		view.add_child(actor)
		actor.set_cues_muted(true)
		actor.set_motion(0., true, 0.)
		actor.sync_presentation(state, false)
		actor.rotation.y = -.34 if heavy else .38
		var target := Vector3(.067,1.10,0.) if heavy else Vector3(.03,1.13,0.)
		camera.position = target + Vector3(0.,.085,-3.75 if heavy else -3.27)
		camera.look_at(target)
		for frame in 14:
			await process_frame
		await RenderingServer.frame_post_draw
		var art := view.get_texture().get_image()
		art.convert(Image.FORMAT_RGBA8)
		page.blit_rect(art, Rect2i(0,0,WIDTH,HEIGHT), Vector2i(i * WIDTH, 0))
		actor.queue_free()
		await process_frame
	view.queue_free()
	var error := page.save_png(output)
	print("Cover render ", output, " ", error_string(error))
	quit(error)
