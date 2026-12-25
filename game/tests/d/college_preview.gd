extends SceneTree
## Render the actual map in Forward+. Pass -- --cards to refresh the two
## lobby images. The remaining views go to the ignored build directory.

const MAP := preload("res://maps/college/college.tscn")
const VIEWS := {
	"atrium": [Vector3(-7.28,4.43,5.92),Vector3(-.24,4.33,-2.05),68.],
	"gallery": [Vector3(-9.25,6.18,7.92),Vector3(2.22,3.73,-5.35),70.],
	"reception": [Vector3(1.32,1.68,1.94),Vector3(0,2.73,-10),58.],
	"library": [Vector3(-10.03,1.84,-13.49),Vector3(-2,1.51,-20.99),72.],
	"door": [Vector3(-30.23,1.94,-7.27),Vector3(-27.42,2.28,-12.18),66.],
	"workstation": [Vector3(-31.36,1.68,-21.06),Vector3(-29.06,.91,-18.51),52.],
	"skills": [Vector3(.48,1.91,18.31),Vector3(0,2.08,12.33),65.],
	"simulation": [Vector3(-17.08,1.77,16.94),Vector3(-21.02,1.14,15.72),63.],
	"clinical": [Vector3(17.08,1.77,16.94),Vector3(21.02,1.14,15.72),63.],
	"water": [Vector3(-17.61,1.61,6.63),Vector3(-13.19,2.3,1.03),71.],
	"spawn": [Vector3(-34.93,1.88,-5.08),Vector3(-26.51,2.06,-7.03),70.],
	"lifts": [Vector3(-23.44,1.95,9.16),Vector3(-26.37,2.23,3.67),71.],
	"lift-hall": [Vector3(35.25,1.98,3.62),Vector3(28.9,2.28,.8),68.],
	"cafe": [Vector3(-2.4,1.96,-2.31),Vector3(0,3.09,9.7),65.],
	"ramp": [Vector3(24.72,1.93,-8.86),Vector3(9.66,4.06,-6.27),73.],
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var level := Node3D.new()
	root.add_child(level)
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = preload("res://maps/daylight.tres")
	level.add_child(world)
	var light := DirectionalLight3D.new()
	light.name = "DirectionalLight3D"
	light.shadow_enabled = true
	light.light_angular_distance = .85
	light.shadow_blur = 1.1
	light.directional_shadow_blend_splits = true
	light.directional_shadow_max_distance = 110.
	level.add_child(light)
	var camera := Camera3D.new()
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(camera)
	var map := MAP.instantiate()
	var start := Time.get_ticks_msec()
	level.add_child(map)
	map.get_node("Hotspot").hide()
	print("Fakeeh built in ", Time.get_ticks_msec() - start, " ms. Bodies ",map.get_node("Geometry").get_child_count())
	if DisplayServer.get_name() == "headless":
		quit()
		return
	var files := ProjectSettings.globalize_path("res://../build/")
	DirAccess.make_dir_recursive_absolute(files)
	for night in [false,true]:
		map.set_night(night)
		var phase := "night" if night else "day"
		for name in VIEWS:
			var view: Array = VIEWS[name]
			camera.position = view[0]
			camera.look_at(view[1])
			camera.fov = view[2]
			for i in 6:
				await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var stem: String = "Fakeeh-" + name + "-" + phase
			if frame.save_png(files + stem + ".png") != OK:
				quit(1)
				return
			if name == "atrium" and "--cards" in OS.get_cmdline_user_args():
				var card := ProjectSettings.globalize_path("res://ui/college_" + phase + ".jpg")
				frame.resize(1024,576,Image.INTERPOLATE_LANCZOS)
				if frame.save_jpg(card,.94) != OK:
					quit(1)
					return
		print("Rendered ",phase," · ",VIEWS.size()," views · ",root.size)
	quit()
