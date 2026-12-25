shader_type spatial;
render_mode specular_disabled;

// The rigid parts share one vertex palette. Alpha zero marks a lamp.
varying flat float lit;
varying flat float carbon;
varying vec3 local_position;
uniform sampler2D panels : source_color, filter_linear_mipmap_anisotropic;

void vertex() {
	lit = 1. - step(.25, COLOR.a);
	carbon = 1. - step(.2, abs(COLOR.a - .5));
	local_position = VERTEX;
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (carbon > .5) {
		vec2 sheet = clamp(local_position.xy * vec2(2.55, -2.7) + .5, 0., 1.) * .47 + .515;
		base += texture(panels, sheet).rgb * .39;
	}
	float edge = 1. - clamp(dot(NORMAL, VIEW), 0., 1.);
	float rim = smoothstep(.48, .94, edge);
	vec3 accent = mix(vec3(.02,.43,.52), vec3(.97,.49,.1), smoothstep(-.3,.5,NORMAL.x));
	ALBEDO = base * (1. - lit);
	EMISSION = base * mix(.13, 1.28, lit) + accent * rim * .26 * (1. - lit);
	ROUGHNESS = .56;
}

void light() {
	float n = dot(NORMAL,LIGHT);
	float shade = .11 + .42 * smoothstep(.02,.23,n) + .33 * smoothstep(.28,.98,n);
	DIFFUSE_LIGHT += shade * ATTENUATION * LIGHT_COLOR / PI;
}
