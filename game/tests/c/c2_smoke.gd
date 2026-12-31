extends SceneTree

const AVATAR := preload("res://cast/avatar.tscn")
const SCAN := preload("res://fx/personal_scan.gd")
const Gear := preload("res://cast/ibrahim_gear.gd")
const Delivery := preload("res://cast/omar_gear.gd")
const Food := preload("res://cast/bucket_model.gd")
const Kitchen := preload("res://combat/omar_kit.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var ibrahim := AVATAR.instantiate()
    var meshari := AVATAR.instantiate()
    ibrahim.configure(&"ibrahim", 0)
    meshari.configure(&"meshari", 1)
    root.add_child(ibrahim)
    root.add_child(meshari)
    assert(ibrahim.get_socket(&"Head").has_node("Visor"))
    assert(ibrahim.get_socket(&"Back").has_node("SpiderRouter"))
    assert(ibrahim._looks.arms.size() == 8 and ibrahim._looks.board.name == "PacketLoss")
    _check_skin(ibrahim, preload("res://cast/ibrahim.glb"))
    _check_ibrahim(ibrahim)
    _check_omer()
    await _check_weezly()
    await _check_akeel()
    assert(meshari.get_socket(&"HandR").get_child_count() == 2)
    assert(meshari.get_socket(&"Back").get_child_count() == 1)
    meshari.set_cues_muted(true)
    var event := GameEvent.new()
    event.kind = &"charge_tell"
    ibrahim.play_event(event)
    meshari.play_event(event)
    assert(ibrahim.get_node("Cues").get_child_count() == 0)
    assert(meshari.has_node("Cues/charge_tell"))
    var scan := SCAN.new()
    root.add_child(scan)
    scan.show_snapshot(Vector3(2, 0, -1))
    assert(scan.get_child_count() == 1)
    var marker := scan.get_child(0) as Node3D
    assert(marker.global_position.is_equal_approx(Vector3(2, .07, -1)))
    ibrahim.configure(&"", -1)
    await create_timer(.45).timeout
    assert(ibrahim.get_socket(&"Head").get_child_count() == 0)
    # The lamp fades in 350 ms, then its hidden node can finish the sound.
    var lamp := meshari.get_node_or_null("Cues/charge_tell") as Node3D
    assert(lamp == null or not lamp.visible)
    assert(scan.get_child_count() == 1)
    await create_timer(.65).timeout
    assert(meshari.get_node("Cues").get_child_count() == 0)
    assert(scan.get_child_count() == 0)
    print("C2 props, reconfigure, muted charge and snapshot lifetime PASS")
    quit()


func _check_weezly() -> void:
    var actor := AVATAR.instantiate()
    actor.configure(&"weezly", 1)
    root.add_child(actor)
    actor.set_cues_muted(true)
    _check_skin(actor, preload("res://cast/weezly.glb"))
    var gear: Node3D = actor._looks
    var body := actor._meshes[0] as MeshInstance3D
    assert(body.material_override.get_shader_parameter(&"badge") == preload("res://cast/weezly_lid.png"))
    assert(is_equal_approx(body.mesh.get_aabb().end.y * actor.get_node("Mannequin").scale.y, 1.874))
    assert(gear._pouch.mesh and actor.get_socket(&"HandR").is_ancestor_of(gear._pouch))
    assert(gear._tin.mesh and actor.get_socket(&"HandL").is_ancestor_of(gear._tin))
    assert(gear._hinge.get_child_count() == 1)
    var state := PawnState.new()
    state.kit = &"weezly"
    actor.sync_presentation(state, true)
    var event := GameEvent.new()
    event.kind = &"melee"
    actor.play_event(event)
    assert(gear._move == &"slap")
    event.kind = &"skill"
    event.value = {"phase": &"draw"}
    actor.play_event(event)
    assert(gear._fx.find_children("*", "AudioStreamPlayer3D", true, false).is_empty())
    event.value = {"phase": &"launch", "id": 8, "point": Vector3.UP, "v": Vector3.FORWARD*32., "large": false}
    actor.play_event(event)
    gear.animate(.025)
    assert(not gear._pouch.visible and gear._fx._flight.has(8))
    event.value = {"phase": &"splat", "id": 8, "point": Vector3.FORWARD*4., "normal": Vector3.UP}
    actor.play_event(event)
    assert(gear._fx._flight.is_empty() and gear._fx._splashes.size() == 1)
    gear.animate(.22)
    assert(gear._pouch.visible)
    event.value = {"phase": &"arm", "id": 9, "point": Vector3.FORWARD*5., "normal": Vector3.UP, "landed": true}
    actor.play_event(event)
    assert(gear._fx._warning.visible and gear._fx._can.visible)
    event.value.phase = &"burst"
    actor.play_event(event)
    await process_frame
    assert(not gear._fx._can.visible and gear._fx._spray.visible)
    actor.sync_presentation(state, false)
    assert(not gear._fx._spray.visible and not gear._fx._cap.visible)
    actor.configure(&"ibrahim", -1)
    await process_frame
    assert(not actor._aim.dual_grip and actor.get_node("Mannequin").scale.is_equal_approx(Vector3.ONE))
    assert(not is_instance_valid(gear))
    actor.queue_free()
    print("Weezly skin, pouch handoff, mute, slap, can burst and cleanup PASS")


func _check_akeel() -> void:
    var actor := AVATAR.instantiate()
    actor.configure(&"akeel", 0)
    root.add_child(actor)
    actor.set_cues_muted(true)
    _check_skin(actor, preload("res://cast/akeel.glb"), false)
    var gear: Node3D = actor._looks
    assert(gear._fan.size() == 3 and actor.get_socket(&"HandR").is_ancestor_of(gear._hand))
    assert(actor.get_socket(&"HandL").is_ancestor_of(gear._metal))
    var state := PawnState.new()
    state.kit = &"akeel"
    state.cooldowns[&"credit_limit"] = 1.7
    actor.sync_presentation(state, true)
    gear.animate(.01)
    assert(gear._guard.visible and not gear._hand.visible)
    var event := GameEvent.new()
    event.kind = &"skill"
    event.value = {"kit": &"akeel", "phase": &"deal", "id": 2, "mode": &"counter", "index": 0,
            "count": 1, "at": Vector3.UP, "end": Vector3.FORWARD * 12., "duration": .4}
    actor.play_event(event)
    gear.animate(.025)
    assert(not gear._guard.visible and gear._fx._active.has(2))
    event.value = {"kit": &"akeel", "phase": &"impact", "id": 2, "at": Vector3.FORWARD}
    actor.play_event(event)
    assert(gear._fx._active.is_empty() and gear._fx._pool.size() == 1)
    assert(gear._fx.find_children("*", "AudioStreamPlayer3D", true, false).is_empty())
    actor.sync_presentation(state, false)
    actor.configure(&"meshari", -1)
    await process_frame
    assert(not is_instance_valid(gear) and not actor._aim.dual_grip)
    actor.queue_free()
    print("Akeel plain thobe, dual cards, snapshot guard, counter, mute and cleanup PASS")


func _check_skin(avatar: Node3D, template: PackedScene, expect_trim := true) -> void:
    var source := template.instantiate()
    var model := source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
    var body := avatar._meshes[0] as MeshInstance3D
    assert(body.mesh == model.mesh and body.mesh.get_surface_count() == 1)
    var ink := body.material_override as ShaderMaterial
    var palette := ink.get_shader_parameter(&"swatches") as Texture2D
    assert(palette.get_height() == 3 and palette.get_width() > 0)
    assert(ink.next_pass != null)
    assert(body.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV)
    var colors: PackedColorArray = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
    var team_fabric := false
    for swatch in colors:
        if absf(swatch.a - .45) < .01:
            team_fabric = true
            break
    assert(team_fabric == expect_trim)
    assert(model.skin.get_bind_count() == 20 and body.skin.get_bind_count() == 20)
    for index in 20:
        assert(body.skin.get_bind_name(index) == model.skin.get_bind_name(index))
        assert(body.skin.get_bind_pose(index).is_equal_approx(model.skin.get_bind_pose(index)))
    source.free()


func _check_badge(mesh: Mesh, material: ShaderMaterial) -> void:
    assert(material.get_shader_parameter(&"badge") == preload("res://cast/omar_badge.png"))
    var arrays := mesh.surface_get_arrays(0)
    var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
    var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
    var bounds := Rect2(.5, .5, 0., 0.)
    for i in colors.size():
        if absf(colors[i].a - .75) < .01:
            bounds = bounds.expand(uv[i])
    assert(bounds.position.is_zero_approx() and bounds.end.is_equal_approx(Vector2.ONE))


func _check_ibrahim(avatar: Node3D) -> void:
    var gear := avatar._looks as Gear
    var visor := avatar.get_socket(&"Head").get_node("Visor") as Node3D
    assert(visor.get_node("Frame").mesh and visor.get_node("Lens").mesh)
    assert(gear.router.get_node("Router").mesh and gear.board.get_node("Deck").mesh)
    assert(gear._keys.instance_count == gear._key_colors.size())
    assert(gear.board.get_node("Deck").mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV)
    for arm in gear.arms:
        assert(arm.get_node("Aerial").mesh == gear.arms[0].get_node("Aerial").mesh)
    var battery := PawnState.new()
    battery.kit = &"ibrahim"
    battery.ammo = 50
    for level in 3:
        battery.cooldowns.battery = [0., 67., 100.][level]
        gear.sync(battery, false)
        gear.animate(.016)
        for i in 3:
            assert(gear.signal_bars[i].mesh and gear.signal_bars[i].visible == (i <= level))
    print("Ibrahim skin, sockets, shared antennas and battery display PASS")


func _check_omer() -> void:
    var avatar := AVATAR.instantiate()
    avatar.configure(&"omar", 1)
    root.add_child(avatar)
    avatar.set_cues_muted(true)
    _check_skin(avatar, preload("res://cast/omar.glb"))
    var gear := avatar._looks as Delivery
    assert(avatar.get_socket(&"Back").has_node("Delivery"))
    assert(avatar.get_socket(&"HandL").has_node("FamilyBucket"))
    assert(gear._bag.get_child(0).mesh == Food.mesh(&"pack"))
    assert(gear._lid.get_child(0).mesh == Food.mesh(&"lid"))
    assert(gear._jar.get_child(0).mesh == Food.mesh(&"flask"))
    assert(gear._pail.get_child(0).mesh == Food.mesh(&"bucket"))
    assert(gear._drum.mesh == Food.mesh(&"drum") and gear._pieces.size() == Kitchen.PORTIONS)
    var body := avatar._meshes[0] as MeshInstance3D
    _check_badge(body.mesh, body.material_override)
    for kind in [&"pack", &"bucket", &"flask"]:
        var part := Food.mesh(kind)
        _check_badge(part, part.surface_get_material(0))
    assert(Food.mesh(&"spill").get_surface_count() == 1)
    assert(Food.mesh(&"drum").surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV)
    assert(Food.mesh(&"spicy").surface_get_material(0).get_shader_parameter(&"hot"))
    var order := PawnState.new()
    order.kit = &"omar"
    for amount in range(Kitchen.PORTIONS + 1):
        order.ammo = amount
        gear.sync(order, true)
        gear.animate(.016)
        var visible := int(gear._drum.visible)
        for drum in gear._pieces:
            visible += int(drum.visible)
        assert(visible == amount)
    order.cooldowns.hot = 2.
    order.cooldowns.buffet = 1.
    gear.sync(order, true)
    gear.animate(.2)
    assert(gear._lid.rotation.x < -.6 and gear._drum.mesh == Food.mesh(&"spicy"))
    for drum in gear._pieces:
        assert(drum.mesh == gear._drum.mesh)
    gear.sync(order, false)
    gear.animate(.4)
    assert(absf(gear._lid.rotation.x) < .01 and gear._drum.mesh == Food.mesh(&"drum"))
    avatar.free()
    print("Omer skin, mount points, shared food, ammo counts, lid and sauce PASS")
