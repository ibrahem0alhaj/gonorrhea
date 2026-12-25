shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

instance uniform float life = 1.0;
instance uniform bool ally = false;
instance uniform bool marked = false;

void vertex() {
	// Stay above the head in world space. Depth test hides the strip behind cover.
	vec4 center = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(0.,0.,0.,1.);
	float size = clamp(12. / max(.01, center.w), .66, 1.24);
	vec2 pixels = vec2(78., 7.) * size * clamp(VIEWPORT_SIZE.y / 720., .94, 2.4);
	center.xy += VERTEX.xy * pixels * 2. / VIEWPORT_SIZE * center.w;
	POSITION = center;
}

void fragment() {
	float x = (UV.x - .034 + .024 * (UV.y - .5)) / .932;
	if (x < -.017 || x > 1.017) { discard; }
	vec3 ink = vec3(.009,.006,.026);
	vec3 bar = ally ? vec3(.078,.94,.644) : vec3(1.,.422,.188);
	if (marked) { bar = vec3(.1,.942,1.); }
	float gap = smoothstep(.0,.018,fract(x * 5.));
	if (UV.y > .168 && UV.y < .832 && x > .0 && x < 1.) {
		ink = mix(ink,x < life ? bar : vec3(.104,.075,.166),gap);
	}
	ALBEDO = ink;
}
