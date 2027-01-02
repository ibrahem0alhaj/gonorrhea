shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float fill = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	float wave = sin(a * 9.0 + TIME * 1.35) * .037 + cos(13.0 * a - TIME * .87) * .045 + sin(a * 21.0) * .024;
	float edge = (.85 + wave) * fill;
	float foam = 1.0 - smoothstep(.01, .025, abs(r - edge));
	float puddle = 1.0 - smoothstep(edge, edge + .012, r);
	vec2 cell = p * 9.0;
	vec2 offset = fract(sin(vec2(dot(floor(cell), vec2(44.7,18.3)),dot(floor(cell), vec2(13.1,71.4)))) * 158.371);
	float d = length(fract(cell) - .35 - offset * .3);
	float bubbles = (1.0 - smoothstep(.10, .14, d)) * step(.67,offset.x) * step(.32,r);
	float rim = smoothstep(.953,.968,r);
	float border = smoothstep(.915,.932,r);
	float ripple = smoothstep(.86, .95, cos(47.0 * r - TIME * 3.5 + wave * 16.0)) * step(.45,r) * puddle;
	ALBEDO = mix(vec3(.35,.69,.91),vec3(.99,.99,.94), max(rim,max(foam, bubbles + .36 * ripple)));
	ALBEDO = mix(ALBEDO, vec3(.014,.21,.36), border * (1.0 - rim));
	ALPHA = max(border, max(.68 * puddle, max(foam, bubbles * fill))) * .95;
}
