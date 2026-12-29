shader_type spatial;
render_mode specular_disabled;
varying vec3 local;
varying flat float glow;
varying flat float index;

void vertex() {
	local = VERTEX;
	index = float(INSTANCE_ID);
	glow = INSTANCE_CUSTOM.r;
}

// Integrate a stroke across a pixel so moving legends don't blink on and off.
float line_coverage(float d, float half_width, float footprint) {
	float h = max(.0001, footprint * .5);
	return clamp((min(d+h,half_width)-max(d-h,-half_width))/(2.*h),0.,1.);
}

void fragment() {
	// Moulded cap, darker bevel, and the short inked legend.
	vec2 p = local.xz / vec2(.028,.027);
	float top = smoothstep(.011,.013,local.y);
	vec2 q = abs(p);
	float bevel = smoothstep(.31,.48,max(q.x,q.y));
	float f = mod(index,5.);
	vec2 width = fwidth(p);
	float legend = line_coverage(p.y+.09,.044,width.y) * line_coverage(p.x,.126+f*.019,width.x);
	legend += line_coverage(p.y-.06,.08,width.y) * line_coverage(p.x-.117,.036,width.x) * step(2.,f);
	legend += line_coverage(p.y-.144,.031,width.y) * line_coverage(p.x+.028,.128,width.x) * step(f,1.);
	vec3 base = mix(vec3(.022,.014,.063),COLOR.rgb,top*(1.-bevel*.42));
	vec3 glyph = COLOR.b > COLOR.r * 1.2 ? vec3(.42,1.,.8) : vec3(.008,.005,.017);
	vec3 ink = mix(base, glyph, clamp(legend*top,0.,1.));
	ALBEDO = ink * .25;
	EMISSION = ink * .85 + vec3(.10,.84,.8)*glow;
	ROUGHNESS = .74;
}

void light() {
	DIFFUSE_LIGHT += smoothstep(-.48,.85,dot(NORMAL,LIGHT))*.68*ATTENUATION*LIGHT_COLOR/PI;
}
