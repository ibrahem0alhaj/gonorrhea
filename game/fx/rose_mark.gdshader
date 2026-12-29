shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform bool upright = false;
uniform float warning : hint_range(0.0, 1.0);
uniform float wave : hint_range(0.0, 1.0);
uniform float opacity = 1.0;

void vertex() {
	if (upright) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
				INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

// Two rounded lobes meet straight, tangent edges at the tip.
float heart(vec2 p) {
	p.x = abs(p.x);
	if (p.y < p.x - .58) {
		return length(p - vec2(.32, -.26)) - .35;
	}
	return (p.x + p.y - .555) * .7071;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radius = length(p);
	float h = heart(p * (upright ? .73 : .82));
	float aa = clamp(fwidth(h), .002, .026);
	float inside = 1.0 - smoothstep(-aa, aa, h);
	float edge = 1.0 - smoothstep(.018-aa, .018+aa, abs(h));
	vec3 berry = vec3(.97, .018, .14);
	vec3 gold = vec3(1.4, .76, .13);
	vec3 ivory = vec3(1.5, 1.36, .96);
	float shine = 1.0 - smoothstep(.04, .09, abs(p.x + .4*p.y + .4));
	if (upright) {
		float rim = 1.0 - smoothstep(.040, .052, abs(h));
		ALBEDO = mix(vec3(.09,.009,.048), berry + vec3(.33,.04,.19) * shine, inside);
		ALBEDO = mix(ALBEDO, ivory, edge);
		ALPHA = opacity * max(inside * .80, rim);
	} else {
		float ring = 1.0 - smoothstep(.014, .023, abs(radius - .977));
		float ticks = smoothstep(.08, .18, cos(atan(p.y,p.x + .00001) * 36.0));
		float timer = warning < 1.0 ? warning : wave;
		float arc = 1.0 - smoothstep(.012, .026, abs(radius - (.92 - .84*timer)));
		float stripe = .5 + .5 * sin((p.x + p.y) * 53.);
		float line = max(edge, ring);
		vec3 ink = mix(berry * .52, berry, inside);
		ink = mix(ink, ivory, edge);
		ink = mix(ink, mix(berry, gold, ticks), ring);
		ALBEDO = mix(ink, gold, arc * .84);
		ALPHA = opacity * max(max(line, arc*.82), (.14 + .13*inside + .08*stripe)
				* (1.0 - smoothstep(.95, 1., radius)));
	}
}
