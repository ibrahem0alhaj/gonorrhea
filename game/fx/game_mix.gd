extends RefCounted
## Keep the player's own actions centered. Other players pan and fade linearly
## from the listener to the edge of their cue's audible radius.


static func position_voice(voice: AudioStreamPlayer3D, radius: float, personal: bool) -> void:
	voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	voice.max_distance = 0. if personal else radius
	voice.panning_strength = 0. if personal else 1.
	voice.attenuation_filter_cutoff_hz = 20500. if personal else 9500.
	voice.attenuation_filter_db = 0. if personal else -6.
	voice.max_db = 0.


static func one_shot(parent: Node3D, clip: AudioStream, at: Vector3, gain: float,
		personal := false, reach := 25.) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = clip
	voice.bus = &"Effects"
	position_voice(voice, reach, personal)
	voice.volume_db = gain
	voice.pitch_scale = randf_range(.97, 1.03)
	parent.add_child(voice)
	voice.global_position = at
	voice.finished.connect(voice.queue_free)
	voice.play()
