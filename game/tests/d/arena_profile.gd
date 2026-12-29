extends SceneTree
## Repeatable Forward+ workload. See source/maps/D21_PERFORMANCE.md.
## Use --fixed-fps 60 for simulation and --disable-vsync for wall time.

const GAME := preload("res://core/main.tscn")
const FX := preload("res://fx/omar_fx.gd")
# Map, night, label, eye, focus.
const ROUTES := [
	[&"port_said", false, "market", Vector3(1.25,2.3,7.4), Vector3(0,2.7,-14)],
	[&"port_said", true, "bay", Vector3(11,3.3,18), Vector3(7,.5,62)],
	[&"port_said", true, "shop", Vector3(-20.8,1.78,7), Vector3(-22.1,1.5,3)],
	[&"fakeeh", false, "atrium", Vector3(1.7,2.1,7.5), Vector3(-1,2,-13)],
	[&"fakeeh", true, "library", Vector3(-12.92,1.84,-14.84), Vector3(2.8,1.6,-16.1)],
	[&"fakeeh", true, "fight", Vector3(.3,2.2,6.1), Vector3(.1,.85,-4)],
]

class TickTimer extends Node:
	var elapsed := 0
	var before: TickTimer

	func _physics_process(_dt: float) -> void:
		elapsed = Time.get_ticks_usec() - before.elapsed if before else Time.get_ticks_usec()


var args := OS.get_cmdline_user_args()
var main: Node3D
var session: PeerSession
var timer := TickTimer.new()
var camera: Camera3D
var out: FileAccess
var mirror: SubViewport
var duration := 360
var fx: FX
var fx_cost := 0.
var output: String
var hud_draws := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if args.is_empty() or DisplayServer.get_name() == "headless":
		push_error("Use a graphical display and pass -- OUTPUT_PREFIX [frames] [images].")
		quit(1)
		return
	output = args[0]
	if args.size() > 1:
		duration = maxi(120, int(args[1]))
	out = FileAccess.open(output + ".jsonl", FileAccess.WRITE)
	if not out:
		push_error("Cannot open " + output + ".jsonl")
		quit(1)
		return
	print("Start ", output, " ", root.size, " ", RenderingServer.get_video_adapter_name(), " ", duration)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var first := TickTimer.new()
	first.process_physics_priority = -500
	timer.process_physics_priority = 500
	timer.before = first
	root.add_child(first)
	root.add_child(timer)
	main = GAME.instantiate()
	main.get_node("HUD/Shell").settings.config_path = "user://d21-profile.cfg"
	root.add_child(main)
	# Keep simulation and HUD live, without the local input or camera overrides.
	main.set_physics_process(false)
	main.set_process(false)
	main.get_node("HUD/Shell").instruments.draw.connect(func(): hud_draws += 1)
	session = main.get_node("Session")
	camera = session.play_camera
	for i in 32:
		await process_frame
	await _sample("menu")
	if session.host(17214) != OK:
		push_error("Could not start the local practice host")
		quit(1)
		return
	session.set_lobby_kit(&"omar")
	session.set_lobby_ready(true)
	await _sample("ready")
	session.set_lobby_ready(false)
	var world: StringName
	var night := false
	for route in ROUTES:
		if world != route[0] or night != route[1]:
			if world:
				session.request_lobby()
			session.set_lobby_arena(route[0])
			world = route[0]
			night = route[1]
			session.set_lobby_night(night)
			session.set_lobby_kit(&"omar")
			session.set_lobby_ready(true)
			session.request_start()
			for i in 20:
				await process_frame
			if session.match_view.lobby.arena_id != world or session.arena.night != night \
					or not camera.current or root.disable_3d:
				push_error("Practice view did not open for " + route[2])
				quit(1)
				return
			mirror = session.arena.find_child("Reflection", true, false)
			if mirror:
				RenderingServer.viewport_set_measure_render_time(mirror.get_viewport_rid(), true)
		await _sample(route[2], route)
	session.leave()
	main.queue_free()
	out.close()
	# The audio mixer drains on wall time even in a fixed-step session.
	var stop := Time.get_ticks_msec() + 260
	while Time.get_ticks_msec() < stop:
		await process_frame
	quit()


func _effects(frame: int) -> void:
	if frame % 12 != 0:
		return
	var start := Time.get_ticks_usec()
	var pos := Vector3(sin(frame*.11)*2.,1.2,2.9)
	fx.react({"phase": &"toss", "id": frame, "start": pos, "v": Vector3(0,1,-8),
			"hot": true, "fan": true}, session.local_pawn)
	for i in 3:
		var at := pos + Vector3((i-1)*1.5,-1.2,-4.7)
		fx.react({"phase": &"splat", "id": frame+i-36, "at": at,
				"hot": true, "heal": false}, session.local_pawn)
		if i == 1:
			fx.react({"phase": &"sauce", "at": at, "up": Vector3.UP}, session.local_pawn)
	fx_cost += (Time.get_ticks_usec() - start) * .001


func _sample(label: String, route: Array = []) -> void:
	if label == "fight":
		seed(21113)
		fx = FX.new()
		main.add_child(fx)
	var warmup := 156 if fx else 60
	var samples := []
	var view := root.get_viewport_rid()
	var reflected_view := mirror.get_viewport_rid() if mirror else RID()
	var start := Time.get_ticks_usec()
	for i in range(-warmup, duration):
		if i == 0:
			hud_draws = 0
		if not route.is_empty():
			var t := TAU * i / duration
			camera.global_position = route[3] + Vector3(.43*sin(t),0.,.32*cos(t))
			camera.look_at(route[4])
		if fx:
			_effects(i + warmup + 1008)
		await process_frame
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var elapsed := (now - start) * .001
		start = now
		if i < 0:
			fx_cost = 0.
			continue
		var reflected := mirror and mirror.render_target_update_mode != SubViewport.UPDATE_DISABLED
		samples.append([elapsed, RenderingServer.viewport_get_measured_render_time_gpu(view),
				RenderingServer.viewport_get_measured_render_time_cpu(view), timer.elapsed * .001,
				root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_measured_render_time_gpu(reflected_view) if reflected else 0.,
				mirror.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) if reflected else 0])
	out.store_line(JSON.stringify({"route": label, "samples": samples, "static": OS.get_static_memory_usage(),
			"vram": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
			"physics": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,
			"nodes": get_node_count(), "bursts_ms": fx_cost, "hud_draws": hud_draws}))
	out.flush()
	var line := PackedStringArray()
	for col in samples[0].size():
		var data := []
		for row in samples:
			data.append(row[col])
		data.sort()
		line.append(str(snappedf(data[data.size()/2], .001)))
	print(label, " ", " ".join(line), " bursts ms ", snappedf(fx_cost, .01), " HUD draws ", hud_draws)
	if "images" in args:
		root.get_texture().get_image().save_png(output + "-" + label + ".png")
	if fx:
		fx.queue_free()
		fx = null
		fx_cost = 0.
