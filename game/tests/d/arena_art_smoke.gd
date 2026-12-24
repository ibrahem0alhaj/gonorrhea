extends SceneTree

const PREVIEW := preload("res://tests/d/party_preview.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var preview = PREVIEW.instantiate()
	root.add_child(preview)
	preview.set_physics_process(false)
	var shell = preview.shell
	preview.get_node("%Count").value = 10
	preview.get_node("%AutoReady").pressed.emit()
	shell.party_lobby.start_requested.emit()
	preview.step_match(3.0)

	var arena: Node3D = preview.get_node("Arena")
	var meshes: Array[MeshInstance3D] = []
	for piece in arena.get_node("Scenery").get_children():
		if piece is MeshInstance3D:
			meshes.append(piece)
			check(piece.mesh is ArrayMesh and piece.material_override is ShaderMaterial, "Batched port scenery")
	check(meshes.size() >= 6, "Districts, walls, old town and bay")
	var west: Array = arena.get_node("Spawns/Team0").get_children()
	var east: Array = arena.get_node("Spawns/Team1").get_children()
	for bank in [west, east]:
		check(bank.size() == 5, "Five team starts per bank")
		for index in range(1, bank.size()):
			check(bank[index - 1].position.distance_to(bank[index].position) >= 3.0, "Team starts spaced 3 m apart")
	if DisplayServer.get_name() != "headless":
		await _measure(preview, meshes)

	# Three scoreless regulation rounds, then sudden death and the same rematch intent as the game.
	for index in 3:
		preview.step_match(120.0)
		preview.step_match(12.0)
		preview.step_match(3.0)
	preview.step_match(30.0)
	preview.step_match(2.0)
	check(shell.get_node("%MatchComplete").visible and shell.get_node("%Rematch").visible and "share the set" in shell.get_node("%Status").text, "Set result card exposes outcome and Play again")
	if DisplayServer.get_name() != "headless":
		await _capture("port-noor-end-card")
	shell.get_node("%Rematch").pressed.emit()
	check(preview.rules.round_number == 1 and preview.rules.round_history.is_empty()
			and preview.rules.scores == [0, 0] and preview.rules.alive.count(true) == 10
			and preview.rules.respawn_left.count(0.0) == 10, "One click starts a clean ten-seat countdown")
	check(not shell.get_node("%MatchComplete").visible and not shell.get_node("%Rematch").visible,
			"Result card clears on countdown")
	print("Port Noor art/rematch smoke: %d failures" % failures)
	quit(1 if failures else 0)


func _measure(preview: Node3D, meshes: Array[MeshInstance3D]) -> void:
	var viewport := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var camera: Camera3D = preview.get_node("Camera3D")
	var overhead := camera.transform
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = Vector3(0, 2.2, 8)
	camera.look_at(Vector3(0, 4, -17))
	await _capture("port-noor")
	var baseline := StandardMaterial3D.new()
	var port_ms := await _gpu_sample(viewport)
	for mesh in meshes:
		mesh.material_override = baseline
	var blockout_ms := await _gpu_sample(viewport)
	for mesh in meshes:
		mesh.material_override = null
	print("720p local GPU median, static view (ms): port %.3f, plain material %.3f" % [port_ms, blockout_ms])
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.transform = overhead


func _gpu_sample(viewport: RID) -> float:
	var samples: Array[float] = []
	for frame in 80:
		await RenderingServer.frame_post_draw
		var elapsed := RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		if frame >= 20 and elapsed > 0.0:
			samples.append(elapsed)
	samples.sort()
	return samples[samples.size() >> 1] if not samples.is_empty() else 0.0


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	print("%s capture: %s" % [name, image.get_size()])
	check(image.get_height() == 720, "720p capture")
	check(image.save_png(ProjectSettings.globalize_path("res://../local/" + name + ".png")) == OK, "Capture saved")


func check(condition: bool, label: String) -> void:
	if not condition:
		push_error(label)
		failures += 1
