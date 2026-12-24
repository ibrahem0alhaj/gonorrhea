shader_type sky;

// Painted sky with two layers of wind-stretched cloud banks.
float clouds(vec2 p) {
	vec2 cell = floor(p);
	vec2 uv = smoothstep(vec2(0.), vec2(1.), fract(p));
	vec4 n = fract(sin(dot(cell, vec2(37., 93.)) + vec4(0., 37., 93., 130.)) * 5432.);
	return mix(mix(n.x, n.y, uv.x), mix(n.z, n.w, uv.x), uv.y);
}

void sky() {
	float t = clamp(EYEDIR.y, 0., 1.);
	vec3 sunny = mix(vec3(1., .84, .6), vec3(.27, .69, .93), smoothstep(.0, .35, t));
	sunny = mix(sunny, vec3(.045, .29, .67), smoothstep(.23, .86, t));
	vec2 uv = EYEDIR.xz / max(.045, t) * vec2(.85, 1.4) + vec2(12., 5.);
	float bank = .65 * clouds(uv) + .25 * clouds(uv * 3.3) + .1 * clouds(uv * 9.);
	float alpha = smoothstep(.54, .56, bank) * smoothstep(.07, .21, t);
	vec3 cloud = mix(vec3(.84, .91, .99), vec3(1., .99, .91), smoothstep(.585, .59, bank));
	COLOR = mix(sunny, cloud, alpha);
}
