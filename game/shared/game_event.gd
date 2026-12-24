class_name GameEvent
extends RefCounted

var event_id: int = 0
var host_tick: int = 0
var kind: StringName = &""
# Source and target are player slots. -1 means absent.
var source: int = -1
var target: int = -1
var position: Vector3 = Vector3.ZERO
var value: Variant = null
