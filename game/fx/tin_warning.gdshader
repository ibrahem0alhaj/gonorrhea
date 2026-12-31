shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float fuse : hint_range(0., 1.) = 0.;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float aa = clamp(fwidth(r), .001, .025);
	float disc = 1. - smoothstep(.982-aa, .982+aa, r);
	float outline = smoothstep(.938-aa, .938+aa, r);
	float outer = smoothstep(.953-aa, .953+aa, r);
	float a = atan(p.y, p.x+.00001);
	float chevrons = smoothstep(.03,.13,cos(a*32. - 50.*r));
	float teeth = step(.885,r)*chevrons;
	float countdown = 1. - smoothstep(.009, .018+aa, abs(r - mix(.14, .945, fuse)));
	float stripes = .5 + .5*sin((p.x + p.y)*43.);
	vec3 coral = vec3(1.,.049,.095);
	vec3 edge = mix(vec3(.03,.006,.03), vec3(1.23,.72,.19), outer);
	ALBEDO = mix(mix(coral, vec3(1.2,.17,.11), stripes), edge, outline);
	ALBEDO = mix(ALBEDO,vec3(1.25,.98,.68),countdown);
	ALPHA = disc*max(.105+.15*fuse,max(outline, max(teeth*.86, countdown*.92)));
}
