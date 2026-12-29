shader_type spatial;
render_mode specular_disabled;

// Each column contains the Blender artist's three inks, lightest first.
uniform sampler2D swatches : source_color, filter_nearest, repeat_disable;
uniform sampler2D badge : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool hot = false;
instance uniform vec4 team_tint : source_color = vec4(0.0);

void fragment() {
	// Camera-relative fill keeps the shapes readable as the player turns.
	float key = dot(NORMAL, vec3(-.54, .691, .481));
	// Antialias just the two ink boundaries. Filter between rows of this
	// material's palette, never between the colours of adjacent materials.
	float w = clamp(.55 * fwidth(key), .0001, .08);
	float middle = 1. - smoothstep(.286-w,.286+w,key);
	float low = 1. - smoothstep(-.24-w,-.24+w,key);
	float band = middle + low;
	vec3 lit = textureLod(swatches,vec2(UV.x,1./6.),0.).rgb;
	vec3 mid = textureLod(swatches,vec2(UV.x,.5),0.).rgb;
	vec3 dark = textureLod(swatches,vec2(UV.x,5./6.),0.).rgb;
	vec3 paint = mix(mix(lit,mid,middle),dark,low);
	// Printed patches use regular UVs. Cut away the clear border before depth is written.
	if (abs(COLOR.a - .75) < .05) {
		vec4 logo = texture(badge, UV);
		if (logo.a < .5) {
			discard;
		}
		paint = logo.rgb;
	}
	float stripe = 1. - step(.2, abs(COLOR.a - .45));
	paint = mix(paint, team_tint.rgb * (1.12 - .19 * band), stripe * team_tint.a);
	float lamp = 1. - step(.2, COLOR.a);
	ALBEDO = paint * .24 * (1. - lamp);
	EMISSION = paint * mix(.81, 1.35, lamp);
	if (hot) {
		EMISSION += vec3(.32, .021, .001) * smoothstep(.01, .25, paint.r);
	}
	ROUGHNESS = .90;
}

void light() {
	// Let the arena sun, shadows and local lights tint the printed colors.
	float direct = .14 + .86 * smoothstep(.0, .24, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += direct * ATTENUATION * LIGHT_COLOR / PI;
}
