shader_type sky;

uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;

// A softly scattered star field. The two offset grids keep the pattern
// continuous as the player pans through north.
float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031,.103,.0973));
	v += dot(v, v.yzx + 31.32);
	return fract((v.x + v.y) * v.z);
}

float stars(vec2 p, float threshold) {
	vec2 cell = floor(p);
	float r = hash(cell);
	vec2 at = fract(p) - vec2(.18) - .64 * vec2(hash(cell + 118.7), hash(cell - 36.2));
	float d = length(at);
	float a = mix(.024,.079,r*r*r);
	return step(threshold,r) * (1. - smoothstep(.0,a,d)) * (.73 + .22 * sin(TIME * 1.44 + r * 317.));
}

void sky() {
	float y = clamp(EYEDIR.y, 0., 1.);
	vec3 moon = normalize(vec3(.29,.332,1.));
	float d = distance(moon,EYEDIR);
	vec3 horizon = mix(vec3(.104,.08,.207), vec3(.37,.147,.128), smoothstep(.28,1.,-EYEDIR.z));
	vec3 color = mix(horizon, vec3(.021,.048,.168), smoothstep(-.025,.245,y));
	color = mix(color, vec3(.003,.007,.041), smoothstep(.16,.84,y));
	color += vec3(.114,.218,.36) * exp(-7.2*d);
	if (!AT_CUBEMAP_PASS && y > .012) {
		vec2 plane = EYEDIR.xz / (1. + y);
		float dust = stars(plane * 69., .958) + .46 * stars(plane * 115. - 5.54, .974);
		color += vec3(.91,.91,1.) * dust * smoothstep(.034,.31,y);

		vec3 sliver = normalize(moon + vec3(-.024,.015,0.));
		float disk = 1. - smoothstep(.042,.044,d);
		float lit = smoothstep(.037,.039,length(EYEDIR - sliver));
		color += vec3(.35,.48,.65) * exp(-44. * abs(d - .039));
		color = mix(color, mix(vec3(.124,.224,.396),vec3(2.24,2.21,1.83),lit), disk);

		vec2 wind = TIME * vec2(.00023,.000088);
		vec2 uv = EYEDIR.xz / (y + .097) * vec2(.092,.194) + wind;
		float lod = clamp(-log2(y) - .65, .0, 3.3);
		float puff = textureLod(vapor,uv,lod).r;
		float curl = textureLod(vapor,uv * 3.75 - wind * 4.,lod+.39).r;
		float rim = textureLod(vapor,uv + vec2(.004,.013),lod).r;
		float density = smoothstep(.534,.72,puff * .81 + curl * .19);
		float silver = smoothstep(-.02,.083,puff - rim);
		vec3 cloud = mix(vec3(.022,.034,.121),vec3(.103,.099,.187),silver);
		cloud += vec3(.155,.18,.263) * exp(-4.2*d);
		color = mix(color, cloud, .67 * density * smoothstep(.008,.107,y));
	}
	COLOR = color;
}
