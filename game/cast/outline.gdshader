shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, skip_vertex_transform;

void vertex() {
	// The modeller chooses which forms get a contour. Leave the face decals clear.
	vec3 pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
	float width = abs(COLOR.a - .75) < .05 ? 0. : UV.y * .016;
	vec3 expanded = pos + (MODELVIEW_NORMAL_MATRIX * NORMAL) * width;
	expanded += normalize(expanded) * width * 1.4;
	POSITION = width > .0001 ? PROJECTION_MATRIX * vec4(expanded, 1.) : vec4(0., 0., -1., 1.);
}

void fragment() {
	ALBEDO = vec3(.0052, .0033, .013);
}
