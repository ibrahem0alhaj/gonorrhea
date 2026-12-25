shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled;

varying vec2 shield;
void vertex() {
	shield = VERTEX.xy;
}

void fragment() {
	float height = smoothstep(-.033, .034, shield.y);
	float side = smoothstep(.085, .15, abs(shield.x));
	float graze = 1. - clamp(dot(NORMAL, VIEW), 0., 1.);
	float band = abs(shield.x + shield.y * .43 - .032 * VIEW.x);
	float shine = 1. - smoothstep(.003, .004, abs(band - .122));
	shine += .53 * (1. - smoothstep(.001, .002, abs(band - .111)));
	shine *= smoothstep(-.024, -.006, shield.y) * (1. - smoothstep(.115, .145, abs(shield.x)));
	ALBEDO = mix(vec3(.05,.8,.74), vec3(.002,.104,.14), height);
	ALBEDO = mix(ALBEDO, vec3(.66,1.,.94), shine);
	ALPHA = clamp(.095 + .12 * height + .29 * side + .14 * graze + .36 * shine, .0, .82);
}
