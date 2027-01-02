class_name InputFrame
extends RefCounted

# Local action bitmask, shared by held and pressed for one simulation step.
enum Action {
	JUMP = 1 << 0,
	DASH = 1 << 1,
	FIRE = 1 << 2,
	AIM = 1 << 3,
	RELOAD = 1 << 4,
	MELEE = 1 << 5,
	SKILL = 1 << 6,
	SHOULDER = 1 << 7,
	WALK = 1 << 8,
	SPRINT = 1 << 9,
	SLIDE = 1 << 10,
	ULTIMATE = 1 << 11,
	CANCEL_CHARGE = 1 << 12,
}

var seq: int = 0
# X is right and Y is back, consistent with Input.get_vector.
var move: Vector2 = Vector2.ZERO
# Aim angles are in radians.
var yaw: float = 0.0
var pitch: float = 0.0
var held: int = 0
var pressed: int = 0


static func read_pace() -> int:
	if Input.is_action_pressed(&"walk"):
		return Action.WALK
	if Input.is_action_pressed(&"sprint"):
		return Action.SPRINT
	return 0
