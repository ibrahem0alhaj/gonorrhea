shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

varying vec3 world;
varying vec3 face;

void vertex() {
	if (UV.x > 7.5) {
		VERTEX.x += sin(TIME * .6 + VERTEX.z * .07) * 1.3;
	} else if (UV.x > 6.5) {
		float drift = TIME * .16 + VERTEX.z * .017;
		VERTEX.xz += vec2(cos(drift), sin(drift)) * 18.;
		VERTEX.y += sin(TIME * .74 + VERTEX.x * .23) * 1.25;
	} else if (UV.x > 5.5) {
		float wave = sin(TIME * 2.65 + VERTEX.x * 1.1 + VERTEX.z * 1.5);
		VERTEX.xz += vec2(.085, .084) * wave;
		VERTEX.y += .064 * wave;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

// Stable in world space, including across adjacent modules and sloped paths.
float hash(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(.1031, .1030, .0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0., 1., fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.,0.)), f.x),
		mix(hash(i + vec2(0.,1.)), hash(i + vec2(1.)), f.x), f.y);
}

void fragment() {
	vec2 p = face.y > .65 ? world.xz : vec2(face.x > .65 ? world.z : world.x, world.y);
	vec3 base = COLOR.rgb;
	float finish = UV.x > 5.5 ? 0. : UV.x;
	vec2 grain = p * 22.0;
	float fleck = hash(floor(grain)) - .5;
	float fade = 1.0 - smoothstep(.3, 1.3, length(fwidth(grain)));
	float mottling = noise2(p * .84) - .5;
	float smudge = noise2(p * 5.6) - .5;
	float mask = 1.0 + fleck * fade * .086;
	if (finish > .5) {
		mask += .128 * mottling + .067 * smudge;
	}
	if (finish > 1.5 && finish < 2.5) {
		mask -= .088 * smoothstep(.14, .16, mottling + smudge * .26);
	}
	if (finish > .5 && abs(finish - 4.) > .25) {
		bool tile = finish > 4.5;
		bool wood = abs(finish - 3.) < .25;
		vec2 uv = p / (tile ? vec2(.19) : wood ? vec2(.24, 3.8) :
			finish < 1.5 ? vec2(1.15, .52) : vec2(1.55, 1.06));
		vec2 aa = max(fwidth(uv), vec2(.0001));
		if (!tile) { uv.x += mod(floor(uv.y), 2.) * .5; }
		vec2 edge = .5 - abs(fract(uv) - .5);
		vec2 seam = 1. - smoothstep(vec2(.006) - aa * .55, vec2(.012) + aa * .55, edge);
		float joint = max(seam.x, seam.y) * (1. - smoothstep(.05, .34, max(aa.x, aa.y)));
		float seed = hash(floor(uv));
		mask += (seed - .5) * (tile ? .26 : .15) - joint * (wood ? .51 : .25);
		if (tile && mod(floor(uv.x) + floor(uv.y), 2.) == 0.) {
			base = mix(base, vec3(.93, .88, .65), .28 * (1. - smoothstep(.12, .45, aa.x)));
		}
	} else if (finish > 3.5) {
		// Flecks of old plaster around doorways.
		float wear = smudge * .58 + mottling + fleck * .13;
		base = mix(base, vec3(.8, .54, .36), .42 * smoothstep(.485, .525, wear));
	}
	// Colors arrive as artist sRGB swatches in packed vertex attributes.
	ALBEDO = pow(base, vec3(2.2)) * mask;
	ROUGHNESS = 1.;
	// Haze softens distant cliffs without obscuring the playable streets.
	FOG = vec4(vec3(.97, .75, .59), smoothstep(76., 188., length(VERTEX)) * .88);
}
