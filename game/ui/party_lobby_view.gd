extends PanelContainer
## Displays a ten-slot snapshot and emits requests for the assigned local slot.

signal mode_requested(mode: StringName)
signal pick_requested(slot: int, kit: StringName)
signal ready_requested(slot: int, ready: bool)
signal uneven_requested(confirmed: bool)
signal rotation_requested(slot: int, consent: bool)
signal swap_requested(slot: int, other_slot: int)
signal start_requested
signal leave_requested

const MODES := [&"receipts", &"left_on_read", &"hotspot"]
const TEAM_NAMES := ["Blue", "Orange"]

var _title := Label.new()
var _mode := OptionButton.new()
var _grid := GridContainer.new()
var _pick := OptionButton.new()
var _ready_pick := CheckButton.new()
var _uneven := CheckButton.new()
var _rotation := CheckButton.new()
var _swap := OptionButton.new()
var _start := Button.new()
var _feedback := Label.new()
var _cells: Array[Label] = []
var _slot := -1


func _ready() -> void:
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	_title.add_theme_font_size_override("font_size", 24)
	column.add_child(_title)
	column.add_child(_mode)
	for text in ["Receipts", "Left on Read", "Hotspot"]:
		_mode.add_item(text)
	_mode.item_selected.connect(func(index: int): mode_requested.emit(MODES[index]))

	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 20)
	column.add_child(_grid)
	for heading in ["Slot", "Player", "Side", "Character", "Status"]:
		_add_cell(heading)
	for index in GameContract.MAX_PLAYERS * _grid.columns:
		_cells.append(_add_cell(""))

	var actions := HBoxContainer.new()
	column.add_child(actions)
	actions.add_child(_pick)
	actions.add_child(_ready_pick)
	actions.add_child(_swap)
	_ready_pick.text = "Ready"
	_pick.item_selected.connect(func(index: int): pick_requested.emit(_slot, _pick.get_item_metadata(index)))
	_ready_pick.toggled.connect(func(ready: bool): ready_requested.emit(_slot, ready))
	_swap.item_selected.connect(func(index: int): swap_requested.emit(_slot, _swap.get_item_id(index)))
	column.add_child(_uneven)
	_uneven.text = "Confirm uneven teams"
	_uneven.toggled.connect(func(confirmed: bool): uneven_requested.emit(confirmed))
	column.add_child(_rotation)
	_rotation.text = "Rotate the extra player if everyone agrees"
	_rotation.toggled.connect(func(consent: bool): rotation_requested.emit(_slot, consent))
	column.add_child(_feedback)
	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	buttons.add_child(_start)
	_start.pressed.connect(func(): start_requested.emit())
	var leave := Button.new()
	leave.text = "Leave"
	leave.pressed.connect(func(): leave_requested.emit())
	buttons.add_child(leave)


func _add_cell(text: String) -> Label:
	var cell := Label.new()
	cell.text = text
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_child(cell)
	return cell


func render(view: Dictionary, local_slot: int, is_host: bool, repick_title := "") -> void:
	var players: Dictionary = view.players
	_slot = local_slot
	var local: Dictionary = players.get(_slot, {})
	var repicking := not repick_title.is_empty()
	_title.text = repick_title if repicking else ("Solo practice" if players.size() == 1 else "Party lobby")
	_mode.select(MODES.find(view.mode))
	_mode.disabled = not is_host or repicking
	for slot in GameContract.MAX_PLAYERS:
		var row: Dictionary = players.get(slot, {})
		var team: int = row.get("team", -1)
		var side := "Free-for-all" if team < 0 else str(TEAM_NAMES[team])
		if players.size() == 1:
			side = "Practice"
		var columns := [
			str(slot + 1), row.get("name", "Open"),
			"—" if row.is_empty() else side,
			str(row.get("kit", &"")).capitalize() if row.get("kit", &"") != &"" else "—",
			"—" if row.is_empty() else ("Ready" if row.ready else "Picking"),
		]
		for col in _grid.columns:
			_cells[slot * _grid.columns + col].text = columns[col]

	_render_picks(players, local)
	_ready_pick.visible = not repicking
	_ready_pick.disabled = local.get("kit", &"") == &""
	_ready_pick.set_pressed_no_signal(local.get("ready", false))
	_uneven.visible = is_host and view.needs_confirmation and not repicking
	_uneven.set_pressed_no_signal(view.uneven_confirmed)
	_rotation.visible = view.needs_confirmation and not local.is_empty() and not repicking
	_rotation.set_pressed_no_signal(local.get("rotate", false))
	_swap.clear()
	_swap.add_item("Swap sides with…")
	_swap.set_item_disabled(0, true)
	if view.mode != &"left_on_read" and not local.is_empty() and not repicking:
		for slot in players:
			if players[slot].team != local.team:
				_swap.add_item(players[slot].name, slot)
	_swap.select(0)
	_swap.visible = _swap.item_count > 1
	_start.text = "Start practice" if players.size() == 1 else "Start match"
	_start.visible = is_host and not repicking
	_start.disabled = not view.can_start


func _render_picks(players: Dictionary, local: Dictionary) -> void:
	var owners := {}
	for slot in players:
		var kit: StringName = players[slot].kit
		if kit != &"":
			owners[kit] = slot
	_pick.clear()
	_pick.add_item("Select character")
	_pick.set_item_disabled(0, true)
	_pick.select(0)
	_pick.disabled = local.is_empty()
	for kit in GameContract.KIT_IDS:
		var owner: int = owners.get(kit, -1)
		var taken := owner >= 0 and owner != _slot
		var label := str(kit).capitalize()
		if taken:
			label += " (locked by %s)" % players[owner].name
		_pick.add_item(label)
		var index := _pick.item_count - 1
		_pick.set_item_metadata(index, kit)
		_pick.set_item_disabled(index, taken)
		if local.get("kit", &"") == kit:
			_pick.select(index)


func show_feedback(message: String) -> void:
	_feedback.text = message
	_feedback.visible = not message.is_empty()


func set_title(text: String) -> void:
	_title.text = text
