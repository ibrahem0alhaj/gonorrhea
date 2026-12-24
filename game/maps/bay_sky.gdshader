shader_type sky;

uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;
uniform vec2 wind = vec2(.00037, .00012);

// The cloud bank is a shallow layer viewed in perspective. Different slices
// catch the sun at different heights, including a cooler, shaded underside.
vec3 cloud_bank(vec3 ray, vec3 sun, vec3 sky, float alignment) {
	vec2 plane = ray.xz / max(.085, ray.y + .042);
	vec2 drift = TIME * wind;
	float lod = max(0., -log2(max(ray.y, .02)) * .98 - 1.07);
	float silver = pow(alignment, 8.);
	vec2 shift = plane * vec2(.091,.106);
	for (int i = 16; i >= 0; --i) {
		float h = float(i) / 16.;
		vec2 uv = vec2(.43,.61) + shift * (1. + (.07 + .115 * ray.y) * h) + drift;
		float body = textureLod(vapor, uv, lod).r;
		float billow = textureLod(vapor, uv * 3.17 - drift * .87 + h * .032, lod + .84).r;
		float grain = textureLod(vapor, uv * 11.25 - drift * 4. + h * .052, lod + 1.77).r;
		float mass = body * .76 + billow * .19 + grain * .05;
		float density = smoothstep(.515, .65, mass - .44 * (h - .37) * (h - .37));
		float shadow = textureLod(vapor, uv + sun.xz * .02, lod + .8).r;
		float light = clamp(.33 + h * 1.04 + (mass - shadow) * 2.28 + .2 * silver, 0., 1.);
		vec3 col = mix(vec3(.465,.557,.694), vec3(1.15,1.03,.88), light);
		col += vec3(1.,.81,.51) * silver * (1. - density) * .54;
		sky = mix(sky, col, density * .53);
	}
	return sky;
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
		vec2 uv = EYEDIR.xz / (y + .14) * vec2(.067,.42) + TIME * wind * 1.59;
		float cirrus = smoothstep(.55,.86,textureLod(vapor, uv, 1.).r);
		color = mix(color, vec3(.94,.95,1.), cirrus * .22 * smoothstep(.15,.57,y));
		color += vec3(2.3,1.95,1.4) * smoothstep(.99979,.9999,facing);
		color = mix(color, cloud_bank(EYEDIR, sun, color, facing), smoothstep(.04,.3,y));
		color += vec3(1.,.75,.51) * .63 * pow(facing, 510.);
	}
	COLOR = color;
}
