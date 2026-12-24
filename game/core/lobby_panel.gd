extends PanelContainer
## Temporary local view for D2. The session owns every selection and transition.

signal kit_selected(kit: StringName)
signal ready_selected(ready: bool)
signal mode_selected(mode: StringName)
signal start_requested
signal leave_requested

var _players := Label.new()
var _kit := OptionButton.new()
var _mode := OptionButton.new()
var _ready_button := Button.new()
var _start := Button.new()
var _local_ready := false


func _ready() -> void:
	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 16)
	add_child(margin)
	var rows := VBoxContainer.new()
	margin.add_child(rows)
	rows.add_child(_players)
	rows.add_child(_mode)
	rows.add_child(_kit)
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	for button in [_ready_button, _start]:
		actions.add_child(button)
	var leave := Button.new()
	leave.text = "Leave"
	actions.add_child(leave)
	leave.pressed.connect(func(): leave_requested.emit())
	for kit in GameContract.KIT_IDS:
		_kit.add_item(String(kit).capitalize())
	_mode.add_item("Receipts · Teams")
	_mode.add_item("Left on Read · Free-for-all")
	_kit.item_selected.connect(func(index: int): kit_selected.emit(GameContract.KIT_IDS[index]))
	_mode.item_selected.connect(func(index: int): mode_selected.emit(&"receipts" if index == 0 else &"left_on_read"))
	_ready_button.pressed.connect(func(): ready_selected.emit(not _local_ready))
	_start.pressed.connect(func(): start_requested.emit())


func render(view: Dictionary, peer_id: int, is_host: bool) -> void:
	var members: Dictionary = view.members
	var local: Dictionary = members[peer_id]
	var lines := PackedStringArray(["Lobby  %d / %d" % [members.size(), GameContract.MAX_PLAYERS]])
	var ordered := members.values()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary): return a.slot < b.slot)
	for player: Dictionary in ordered:
		var name := "You" if player.slot == local.slot else "P%d" % (player.slot + 1)
		var side := "Team %d" % (player.team + 1) if player.team >= 0 else "FFA"
		lines.append("%s · %s · %s · %s" % [name, String(player.kit).capitalize(), side,
			"Ready" if player.ready else "Waiting"])
	_players.text = "\n".join(lines)
	for i in GameContract.KIT_IDS.size():
		var kit := GameContract.KIT_IDS[i]
		var taken := ordered.any(func(player: Dictionary): return player.slot != local.slot and player.kit == kit)
		_kit.set_item_disabled(i, taken)
	_kit.select(GameContract.KIT_IDS.find(local.kit))
	_mode.select(0 if view.mode == &"receipts" else 1)
	_mode.disabled = not is_host
	_local_ready = local.ready
	_ready_button.visible = members.size() > 1
	_ready_button.text = "Unready" if _local_ready else "Ready"
	_start.visible = is_host
	_start.disabled = not view.can_start
	_start.text = "Start practice" if members.size() == 1 else "Start match"
