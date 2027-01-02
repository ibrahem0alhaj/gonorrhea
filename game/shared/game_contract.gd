class_name GameContract
extends RefCounted

const COMPATIBILITY_VERSION: int = 1
const MAX_PLAYERS: int = 10
const TEAM_FFA: int = -1

const KIT_IDS: Array[StringName] = [
	&"ibrahim", &"akeel", &"bajunaid", &"omar", &"weezly",
	&"muath", &"adham", &"osama", &"meshari", &"abdulaziz",
]
const MODE_IDS: Array[StringName] = [&"receipts", &"left_on_read", &"hotspot"]

const WORLD_LAYER: int = 1 << 0
const PAWN_LAYER: int = 1 << 1
const ZONE_LAYER: int = 1 << 2

const CAPSULE_HEIGHT: float = 1.8
const CAPSULE_RADIUS: float = 0.38
const CAPSULE_CENTER_Y: float = 0.9


static func max_health(kit: StringName) -> float:
	match kit:
		&"omar": return 300.
		&"adham": return 200.
		&"ibrahim", &"weezly", &"akeel": return 175.
		_: return 100.


static func dash_time(kit: StringName) -> float:
	match kit:
		&"omar": return 10.
		&"ibrahim": return 8.
		_: return 7.
