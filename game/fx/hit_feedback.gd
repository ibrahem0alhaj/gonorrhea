extends AudioStreamPlayer
## Listen only to the local player's confirmed hit marker, including the practice target.
const Mix := preload("res://fx/game_mix.gd")
const Bank := Mix.Bank
const TAG := Bank.SFX[&"tag"]
const FINISH := Bank.SFX[&"finish"]
const HEAL := Bank.SFX[&"heal"]
const FINISH_PITCH := [1., 1.04, 1.08, 1.12, 1.18]
var _again := 0


func _ready() -> void:
	bus = &"Effects"


func reset() -> void:
	stop()
	_again = 0


func confirm(eliminated: bool, healed: bool, streak := 1) -> void:
	var now := Time.get_ticks_msec()
	# Throttle held beams and burn ticks. A KO always supersedes a regular hit.
	if not eliminated and now < _again:
		return
	if eliminated:
		# One ready-made finish effect. Keep its attack consistent across all kits.
		var step := streak-1 if streak >= 1 and streak <= FINISH_PITCH.size() else 0
		_again = now + 350
		stream = FINISH
		pitch_scale = FINISH_PITCH[step]
		volume_db = -5. + step*.25
	else:
		_again = now + (350 if healed else 135)
		stream = HEAL if healed else TAG
		volume_db = Mix.gain(-8.) if healed else -6.25
		pitch_scale = Mix.pitch() if healed else 1.
	play()
