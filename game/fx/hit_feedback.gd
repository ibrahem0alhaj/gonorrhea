extends AudioStreamPlayer
## Listen only to the local player's confirmed hit marker, including the practice target.
const Mix := preload("res://fx/game_mix.gd")
const Bank := Mix.Bank
const TAG := Bank.SFX[&"tag"]
const FINISH := Bank.SFX[&"finish"]
const HEAL := Bank.SFX[&"heal"]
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
	volume_db = Mix.gain(-5. if eliminated else -8. if healed else -8.5)
	pitch_scale = Mix.pitch()
	play()
