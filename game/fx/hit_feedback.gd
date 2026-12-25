extends AudioStreamPlayer
## Listen only to the local player's confirmed hit marker, including the practice target.
const TAG := preload("res://audio/combat/tag.wav")
const FINISH := preload("res://audio/combat/finish.wav")
const HEAL := preload("res://audio/combat/pulse.wav")
var _again := 0


func _ready() -> void:
	bus = &"Effects"


func confirm(eliminated: bool, healed: bool) -> void:
	var now := Time.get_ticks_msec()
	# Throttle held beams and burn ticks. A KO always supersedes a regular hit.
	if not eliminated and now < _again:
		return
	_again = now + (350 if healed or eliminated else 170)
	stream = FINISH if eliminated else HEAL if healed else TAG
	volume_db = -6. if eliminated else -10. if healed else -14.
	pitch_scale = randf_range(.977, 1.023)
	play()
