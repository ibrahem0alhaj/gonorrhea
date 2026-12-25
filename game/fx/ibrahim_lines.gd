extends Node
## Local voice only. Ultimate calls take priority over incidental jokes.
const CUES := preload("res://audio/sound_bank.gd").VOICE
var _voice := AudioStreamPlayer.new()
var _last := {}
var _quiet_until := 0


func _ready() -> void:
	_voice.bus = &"Voice"
	_voice.volume_db = -6.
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
