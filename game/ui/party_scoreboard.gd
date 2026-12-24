extends PanelContainer

const ROUND_COUNT := 3
const TEAM_NAMES := ["Blue", "Orange"]

var _table := GridContainer.new()
var _team_results := Label.new()


func _ready() -> void:
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var title := Label.new()
	title.text = "Set scoreboard"
	title.add_theme_font_size_override("font_size", 20)
	column.add_child(title)
	column.add_child(_team_results)
	_table.columns = 5
	_table.add_theme_constant_override("h_separation", 12)
	column.add_child(_table)


func render(history: Array[Dictionary], players: Dictionary, total_kos: Array[int],
		total_deaths: Array[int], mode: StringName, team_wins: Array[int]) -> void:
	for cell in _table.get_children():
		_table.remove_child(cell)
		cell.queue_free()
	for caption in ["Player", "R1", "R2", "R3", "Total K/D"]:
		_cell(caption)

	var slots := players.keys()
	slots.sort()
	for slot in slots:
		_cell(players[slot].name)
		for round_index in ROUND_COUNT:
			if round_index < history.size():
				var round_result := history[round_index]
				_cell("%d/%d" % [round_result.kos[slot], round_result.deaths[slot]])
			else:
				_cell("—")
		_cell("%d/%d" % [total_kos[slot], total_deaths[slot]])
	_team_results.visible = mode != &"left_on_read"
	if _team_results.visible:
		var scores := PackedStringArray()
		for index in ROUND_COUNT:
			if index < history.size():
				var result := history[index]
				var winner: int = result.winner
				var outcome := "Draw" if winner < 0 else "%s wins" % TEAM_NAMES[winner]
				scores.append("R%d  %d–%d  %s" % [index + 1, result.scores[0], result.scores[1], outcome])
		_team_results.text = "Round wins  Blue %d–%d Orange" % team_wins
		if not scores.is_empty():
			_team_results.text += "\n" + "\n".join(scores)


func _cell(text: String) -> void:
	var cell := Label.new()
	cell.text = text
	if _table.get_child_count() < _table.columns:
		cell.tooltip_text = "Knockouts / deaths" if text != "Player" else ""
	_table.add_child(cell)
