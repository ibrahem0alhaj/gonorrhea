extends SceneTree

const AVATAR := preload("res://cast/avatar.tscn")
const SCAN := preload("res://fx/personal_scan.gd")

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
    assert(meshari.get_node("Cues").get_child_count() == 0)
    assert(scan.get_child_count() == 1)
    await create_timer(.65).timeout
    assert(scan.get_child_count() == 0)
    print("C2 props, reconfigure, muted charge and snapshot lifetime PASS")
    quit()
