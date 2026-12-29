shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

// Project onto the visible surface so tiles, the raised compass and the ECG
// print all receive the sauce. The thin box follows the host's ground normal.
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D surface_normal : hint_normal_roughness_texture, filter_nearest, repeat_disable;
varying flat mat4 view_to_pool;
varying flat float seed;

void vertex() {
	view_to_pool = inverse(MODELVIEW_MATRIX);
	seed = dot(MODEL_MATRIX[3].xz, vec2(3.7, 8.3));
}

void fragment() {
	float depth = textureLod(scene_depth, SCREEN_UV, 0.).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., depth, 1.);
	vec3 p = (view_to_pool * vec4(view.xyz / view.w, 1.)).xyz;
	vec3 n = textureLod(surface_normal, SCREEN_UV, 0.).xyz * 2. - 1.;
	if (abs(p.y) > .085 || normalize((view_to_pool * vec4(n,0.)).xyz).y < .7) {
		discard;
	}
	vec2 uv = p.xz;
	float angle = atan(uv.y, uv.x) + seed;
	float d = length(uv);
	float wave = .062 * sin(7.*angle) + .034 * sin(11.*angle + 1.7) + .024 * sin(3.*angle + TIME*3.);
	float rim = d + wave * smoothstep(.35, .85, d);
	float edge = min(.09, max(.003, fwidth(rim)));
	float fade = 1. - smoothstep(.91-edge,.91+edge,rim);
	vec3 sauce = mix(vec3(.31,.004,.023), vec3(1.15,.019,.003), 1.-smoothstep(.77,.81,rim));
	sauce = mix(sauce, vec3(1.45,.19,.002),1.-smoothstep(.46,.56,rim));
	float fleck = abs(rim - .72 + .02*sin(6.*angle));
	sauce = mix(sauce,vec3(1.7,.70,.048),(1.-smoothstep(.017,.045,fleck))*smoothstep(.0,.17,sin(angle*3.)));
	// Two-tone bubbles open and collapse at different times along the trail.
	vec2 grid = uv * 3.1 + seed;
	float t = fract(TIME * 1.41 + dot(floor(grid), vec2(.31,.67)));
	vec2 cell = fract(grid) - .5;
	float r = length(cell) - .19 * t;
	float fizz = (1.-smoothstep(.025,.069,abs(r))) * (1.-smoothstep(.62,1.,t));
	sauce += vec3(.9,.62,.08) * fizz;
	ALBEDO = sauce;
	ALPHA = fade * .98;
}
