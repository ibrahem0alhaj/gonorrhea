shader_type sky;

uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;
uniform vec2 wind = vec2(.00037, .00012);

// Follow the projected cloud bank with a single contour, so the warm and
// cool shapes will move with the cloud instead of sliding over the screen.
vec3 cloud_bank(vec3 ray, vec3 sun, vec3 sky, float alignment) {
	vec2 plane = ray.xz / max(.085, ray.y + .042);
	vec2 drift = TIME * wind;
	float lod = max(.32, -log2(max(ray.y, .02)) * 1.25 - .74);
	float silver = pow(alignment, 8.);
	vec2 shift = plane * vec2(.066,.092);
	float silhouette = 0.;
	float light = 0.;
	float weight = 0.;
	for (int i = 0; i <= 8; ++i) {
		float h = float(i) / 8.;
		vec2 uv = vec2(.43,.61) + shift * (1. + (.07 + .115 * ray.y) * h) + drift;
		float body = textureLod(vapor, uv, lod).r;
		float billow = textureLod(vapor, uv * 3.17 - drift * .87 + h * .032, lod + .84).r;
		float mass = body * .885 + billow * .115;
		float depth = mass - .44 * (h - .37) * (h - .37);
		silhouette = max(silhouette, depth);
		float density = smoothstep(.50,.59,depth);
		float shadow = textureLod(vapor, uv + sun.xz * .02, lod + .8).r;
		light += density * (h + (mass - shadow) * 1.3);
		weight += density;
	}
	light = light / max(weight,.01) + .21 * silver;
	vec3 paint = mix(vec3(.10,.248,.695), vec3(.419,.719,1.07), smoothstep(.309,.349,light));
	paint = mix(paint, vec3(1.27,1.18,.96), smoothstep(.465,.49,light));
	float rim = (1. - smoothstep(.575,.589,silhouette)) * smoothstep(.32,.38,light);
	paint = mix(paint, vec3(1.55,1.04,.58), rim);
	return mix(sky, paint, smoothstep(.549,.565,silhouette));
}

void sky() {
	vec3 sun = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(.41,.68,.61));
	float y = max(0., EYEDIR.y);
	float facing = max(0., dot(EYEDIR, sun));
	vec3 horizon = mix(vec3(.85,.78,.69), vec3(1.15,.79,.47), facing * facing);
	vec3 color = mix(horizon, vec3(.205,.56,.91), smoothstep(.0, .365, y));
	color = mix(color, vec3(.032,.177,.48), smoothstep(.23, .93, y));
	color += vec3(1.,.81,.63) * (pow(facing, 5.) * .27 + pow(facing, 84.) * .65);
	if (!AT_CUBEMAP_PASS && y > .035) {
		// The radiance cube keeps the full daylight gradient used by the scene.
		vec3 blue = mix(vec3(.005,.49,.94), vec3(.008,.042,.53), smoothstep(.17,.79,y));
		color = mix(color, blue, .94 * smoothstep(.035,.263,y) * (1. - pow(facing,18.)));
		vec2 uv = EYEDIR.xz / (y + .14) * vec2(.067,.42) + TIME * wind * 1.59;
		float cirrus = smoothstep(.68,.78,textureLod(vapor, uv, 1.).r);
		color = mix(color, vec3(.56,.94,1.), cirrus * .22 * smoothstep(.15,.57,y));
		color += vec3(2.3,1.95,1.4) * smoothstep(.99979,.9999,facing);
		color = mix(color, cloud_bank(EYEDIR, sun, color, facing), smoothstep(.04,.22,y));
		color += vec3(1.,.75,.51) * .63 * pow(facing, 510.);
	}
	COLOR = color;
}
