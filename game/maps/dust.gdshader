shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_never, fog_disabled;

varying float opacity;

// A looping world-space volume keeps the motes sparse and independent of
// how far the player runs. Fade near the camera, the crosshair and the edges.
void vertex() {
	vec3 seed = MODEL_MATRIX[3].xyz;
	float phase = seed.x * 3.7 + seed.z;
	vec3 drift = vec3(.45, .034, .16) * TIME;
	drift.y += sin(TIME * .81 + phase) * .22;
	drift.z += sin(TIME * .39 + seed.y) * .28;
	vec3 delta = mod(seed + drift - CAMERA_POSITION_WORLD + 9., 18.) - 9.;
	float d = length(delta);
	vec3 center = mat3(VIEW_MATRIX) * delta;
	float spread = length(center.xy) / max(d, .01);
	float glow = .66 + .33 * sin(phase + TIME * 1.73);
	opacity = smoothstep(1.1, 2.4, d) * (1. - smoothstep(6., 8.9, d)) * glow;
	opacity *= smoothstep(.055,.29,spread) * (1. - smoothstep(9., 23., CAMERA_POSITION_WORLD.y));
	vec2 size = vec2(.026, .019) * (.65 + .5 * fract(phase));
	POSITION = PROJECTION_MATRIX * vec4(center + vec3(VERTEX.xy * size, 0.), 1.);
}

void fragment() {
	float radius = length(UV * 2. - 1.);
	ALBEDO = vec3(1.,.8,.41);
	ALPHA = (1. - smoothstep(.0, 1., radius)) * opacity * .42;
}
