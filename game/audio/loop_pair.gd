extends Node
## Exactly two voices even when a player crosses a doorway several times
## during one fade. A new transition starts at the current mix.
var _voices: Array[AudioStreamPlayer] = []
var _fade: Tween
var _current: AudioStream
var _level := 0.


func _init(bus: StringName) -> void:
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = bus
		player.volume_linear = 0.
		add_child(player)
		_voices.append(player)


func switch_to(stream: AudioStream, db := 0., seconds := .52) -> void:
	if stream == _current and is_equal_approx(db, _level):
		return
	_current = stream
	_level = db
	if _fade:
		_fade.kill()
	var next := _voices[0]
	if _voices[1].stream == stream or (next.stream != stream and _voices[1].volume_linear < next.volume_linear):
		next = _voices[1]
	_fade = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for player in _voices:
		if stream and player == next:
			if player.stream != stream or not player.playing:
				player.volume_linear = 0.
				player.stream = stream
				player.play()
			_fade.tween_property(player, "volume_linear", db_to_linear(db), seconds)
		else:
			_fade.tween_property(player, "volume_linear", 0., seconds)
			_fade.tween_callback(player.stop).set_delay(seconds)
