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

void fragment() {
	// Moulded cap, darker bevel, and the short inked legend.
	vec2 p = local.xz / vec2(.028,.027);
	float top = smoothstep(.011,.013,local.y);
	vec2 q = abs(p);
	float bevel = smoothstep(.31,.48,max(q.x,q.y));
	float f = mod(index,5.);
	float legend = step(abs(p.y+.09),.044) * step(abs(p.x),.126+f*.019);
	legend += step(abs(p.y-.06),.08) * step(abs(p.x-.117),.036) * step(2.,f);
	legend += step(abs(p.y-.144),.031) * step(abs(p.x+.028),.128) * step(f,1.);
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
