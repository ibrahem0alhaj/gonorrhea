class_name PawnState
extends RefCounted

var slot: int = -1
var kit: StringName = &""
var team: int = GameContract.TEAM_FFA
var position: Vector3 = Vector3.ZERO
var velocity: Vector3 = Vector3.ZERO
# Yaw is in radians. Position is at the pawn's feet.
var yaw: float = 0.0
var hp: float = 100.0
var shield: float = 0.0
var ammo: int = 0
# Action ID -> seconds remaining.
var cooldowns: Dictionary[StringName, float] = {}
