extends RefCounted
## Shared tuning. A kit only needs an entry here when its movement is ready.
## Jump height stays common. Kit-specific dashes are handled by the pawn.

enum Weight { LIGHT, STANDARD, HEAVY }
const KIT_WEIGHTS := {&"ibrahim": Weight.LIGHT, &"omar": Weight.HEAVY}

var run := 7.0
var walk := 3.15
var sprint := 9.45
var acceleration := 60.0
var braking := 82.0
var air_control := 18.0
var slide_speed := 11.8
var slide_time := .70
var turn_rate := 1.78


static func for_kit(kit: StringName):
	return new(KIT_WEIGHTS.get(kit, Weight.STANDARD))


func _init(weight := Weight.STANDARD) -> void:
	match weight:
		Weight.LIGHT:
			run = 7.65
			walk = 3.5
			sprint = 10.15
			acceleration = 77.
			braking = 98.
			air_control = 23.
			slide_speed = 12.45
			slide_time = .63
			turn_rate = 2.23
		Weight.HEAVY:
			run = 6.15
			walk = 2.85
			sprint = 8.35
			acceleration = 47.
			braking = 65.
			air_control = 15.
			# Lower entry speed, longer glide. Keep a useful escape on every build.
			slide_speed = 10.7
			slide_time = .80
			turn_rate = 1.38
