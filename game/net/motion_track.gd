extends RefCounted
## Render remote movement behind the newest host sample, without extrapolating.

const BUFFER_TICKS := 6.0
const MAX_SAMPLES := 12
var _samples: Array[Dictionary] = []
var _playhead := 0.0


func push(tick: int, position: Vector3, yaw: float, reset: bool) -> void:
	if reset:
		_samples.clear()
	if _samples.is_empty():
		_playhead = tick - BUFFER_TICKS
	elif tick <= _samples.back().tick:
		return
	_samples.append({"tick": tick, "position": position, "yaw": yaw})
	if _samples.size() > MAX_SAMPLES:
		_samples.pop_front()


func advance(delta: float) -> Transform3D:
	var newest: Dictionary = _samples.back()
	var buffered: float = newest.tick - _playhead
	var rate := clampf(1.0 + (buffered - BUFFER_TICKS) * 0.035, 0.85, 1.15)
	_playhead = minf(newest.tick, _playhead + delta * Engine.physics_ticks_per_second * rate)
	while _samples.size() > 2 and _samples[1].tick <= _playhead:
		_samples.pop_front()
	var first := _samples[0]
	var last := _samples[mini(1, _samples.size() - 1)]
	var weight := clampf((_playhead - first.tick) / maxf(1.0, last.tick - first.tick), 0.0, 1.0)
	var position: Vector3 = first.position.lerp(last.position, weight)
	var yaw := lerp_angle(first.yaw, last.yaw, weight)
	return Transform3D(Basis(Vector3.UP, yaw), position)
