extends Node
## Local voice only. Ultimate calls take priority over incidental jokes.
const CUES := {
	&"accept": preload("res://fx/ibrahim/accept.wav"),
	&"hunt": preload("res://fx/ibrahim/hunt.wav"),
	&"task": preload("res://fx/ibrahim/task.wav"),
	&"lag": preload("res://fx/ibrahim/lag.wav"),
	&"win": preload("res://fx/ibrahim/win.wav"),
	&"outage": preload("res://fx/ibrahim/outage.wav"),
	&"enjoy": preload("res://fx/omar/enjoy.wav"),
	&"move": preload("res://fx/omar/move.wav"),
	&"spicy": preload("res://fx/omar/spicy.wav"),
	&"catch": preload("res://fx/omar/catch.wav"),
	&"open": preload("res://fx/omar/open.wav"),
	&"fresh": preload("res://fx/omar/fresh.wav"),
	&"empty": preload("res://fx/omar/empty.wav")
}
var _voice := AudioStreamPlayer.new()
var _last := {}
var _quiet_until := 0


func _ready() -> void:
	_voice.bus = &"Voice"
	_voice.volume_db = -3.
	add_child(_voice)


func say(key: StringName) -> void:
	var now := Time.get_ticks_msec()
	if key not in [&"outage",&"win",&"open"]:
		if _voice.playing or now < _quiet_until or now < _last.get(key, 0):
			return
	_last[key] = now + 32000
	_quiet_until = now + 7500
	_voice.stream = CUES[key]
	_voice.play()


func clear() -> void:
	_voice.stop()
