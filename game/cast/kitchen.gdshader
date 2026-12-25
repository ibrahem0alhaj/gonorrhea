shader_type spatial;
render_mode specular_disabled;

uniform bool hot = false;
uniform sampler2D canvas : source_color, filter_linear_mipmap_anisotropic;
varying vec2 cloth_uv;
varying flat float cloth;
varying flat float lamp;

void vertex() {
	cloth = 1. - step(.2, abs(COLOR.a - .5));
	lamp = 1. - step(.25, COLOR.a);
	cloth_uv = clamp(VERTEX.xy * vec2(1.8, -2.52) + .5, 0., 1.) * .47 + .515;
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (cloth > .5) {
		base = mix(base, texture(canvas, cloth_uv).rgb, .36);
	}
	float edge = 1. - clamp(dot(NORMAL, VIEW), 0., 1.);
	vec3 rim = mix(vec3(.025,.26,.37),vec3(1.,.47,.09),smoothstep(-.4,.32,NORMAL.x));
	ALBEDO = base * (1. - lamp);
	EMISSION = base * mix(.125, 1.21, lamp) + rim * .25 * smoothstep(.52,.94,edge);
	if (hot) {
		EMISSION += vec3(.28,.023,.001);
	}
	ROUGHNESS = .72;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float shade = .14 + .43 * smoothstep(.01,.21,n) + .30 * smoothstep(.26,.99,n);
	DIFFUSE_LIGHT += shade * ATTENUATION * LIGHT_COLOR / PI;
}
