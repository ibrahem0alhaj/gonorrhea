shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;

uniform sampler2D paint : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D zbuf : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D geometry : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform float ink_weight : hint_range(0.,1.) = .90;
uniform float hue_weight : hint_range(0.,1.) = .83;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1., 1.);
}

float distance_at(vec2 uv, vec2 inv_z) {
	float z = textureLod(zbuf, uv, 0.).r;
	return 1. / max(.00001, inv_z.x * z + inv_z.y);
}

vec3 normal_at(vec2 uv) {
	return textureLod(geometry, uv, 0.).xyz * 2. - 1.;
}

// Work on linear HDR after the map's real lights, contact shadows, AO and haze.
// Transparent glass, sprites and the HUD are composited after this pass.
vec3 press(vec3 base, float light) {
	float lightness = sqrt(max(.0,light));
	float mids = smoothstep(.22, .48, lightness);
	float key = smoothstep(.65, .84, lightness);
	float shadow = 1. - mids;
	vec3 rich = max(mix(vec3(light), base, 1.28), vec3(.0));
	rich *= mix(vec3(.8,.8,1.0), vec3(.93,.935,1.05), mids);
	rich *= mix(vec3(1.), vec3(1.26,1.14,.97), key);
	rich += vec3(.007,.002,.017) * shadow;
	return rich;
}

void fragment() {
	vec2 p = SCREEN_UV;
	vec2 inv_z = vec2(INV_PROJECTION_MATRIX[2].w, INV_PROJECTION_MATRIX[3].w);
	vec2 dimensions = vec2(textureSize(zbuf, 0));
	vec2 du = vec2(1./dimensions.x, 0.);
	vec2 dv = vec2(0., 1./dimensions.y);
	vec3 base = textureLod(paint, p, 0.).rgb;
	float center = distance_at(p, inv_z);
	vec3 n = normal_at(p);
	vec4 depths = vec4(distance_at(p+du,inv_z), distance_at(p-du,inv_z),
						distance_at(p+dv,inv_z), distance_at(p-dv,inv_z));
	// Opposite taps cancel the gradient on tilted walls and the ground plane.
	vec4 diff = (depths - vec4(center)) / max(center, .1);
	vec2 curves = diff.xz + diff.yw;
	float scale = clamp(dimensions.y / 800., .68, 2.1);
	float boundary = smoothstep(.008, .035, max(curves.x,curves.y)*scale);
	float outer = smoothstep(.012,.06, max(-curves.x,-curves.y)*scale);
	vec4 crease = vec4(dot(n,normal_at(p+du)), dot(n,normal_at(p-du)),
						dot(n,normal_at(p+dv)), dot(n,normal_at(p-dv)));
	float turn = 1. - min(min(crease.x,crease.y),min(crease.z,crease.w));
	float join = smoothstep(.34, .91, turn) * (1.-outer);
	float fade = 1.-smoothstep(17.,62.,center);
	// Near actors already have model contours with MSAA coverage. A second
	// full-strength depth outline flickers over cloth folds as the camera moves.
	float close_detail = 1. - smoothstep(3.6,7.0,center);
	float rim = max(boundary, .38*outer);
	float opacity = max(rim*(1.-.72*close_detail), join*(.64-.51*close_detail));
	float light = dot(base,vec3(.2126,.7152,.0722));
	float protect = smoothstep(.84,2.,light);
	// Let existing close-up detail, atmospheric distance and bright light sources carry their own color.
	float nearby = smoothstep(3.5,8.,center);
	float strength = (1.-protect) * (1.-smoothstep(56.,134.,center));
	vec3 print_color = mix(base, press(base,light), hue_weight * strength * mix(.45,1.,nearby));
	float line = opacity * mix(.22,.98,fade) * strength * ink_weight * mix(.54,1.,nearby);
	ALBEDO = mix(print_color, vec3(.012,.005,.027), line);
	ALPHA = 1.;
}
