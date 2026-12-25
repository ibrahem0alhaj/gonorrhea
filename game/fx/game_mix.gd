extends RefCounted
## Shared path for world cues. Persistent sources (movement, reload and beam)
## have fixed player counts per pawn. Transient sources share these budgets.
const Bank := preload("res://audio/sound_bank.gd")
const LOCAL := &"local_one_shots"
const WORLD := &"world_one_shots"
const MAX_LOCAL := 8
const MAX_WORLD := 20


static func pitch(bias := 1.) -> float:
	# Shift the centre of the variation for character weight, within the same limits.
	return randf_range(maxf(.93, bias - .07), minf(1.07, bias + .07))


static func gain(db: float) -> float:
	return db + randf_range(-.85, .65)


static func position_voice(voice: AudioStreamPlayer3D, radius: float, personal: bool) -> void:
	voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	voice.max_distance = 0. if personal else radius
	voice.panning_strength = 0. if personal else 1.
	voice.attenuation_filter_cutoff_hz = 20500. if personal else 9500.
	voice.attenuation_filter_db = 0. if personal else -6.
	voice.max_db = 0.


static func one_shot(parent: Node3D, clip: AudioStream, at: Vector3, db: float,
		personal := false, reach := 25., vary := true) -> AudioStreamPlayer3D:
	var group := LOCAL if personal else WORLD
	if parent.get_tree().get_node_count_in_group(group) >= (MAX_LOCAL if personal else MAX_WORLD):
		return null
	var voice := AudioStreamPlayer3D.new()
	voice.stream = clip
	voice.bus = &"Effects"
	position_voice(voice, reach, personal)
	voice.volume_db = gain(db) if vary else db
	voice.pitch_scale = pitch() if vary else 1.
	parent.add_child(voice)
	voice.global_position = at
	voice.add_to_group(group)
	voice.finished.connect(voice.queue_free)
	voice.play()
	return voice
