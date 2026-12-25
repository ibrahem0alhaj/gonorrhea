shader_type spatial;
render_mode specular_disabled;

uniform sampler2D portrait : source_color, filter_linear_mipmap_anisotropic;
uniform bool nylon = false;
uniform sampler2D fabric : source_color, filter_linear_mipmap_anisotropic;
instance uniform vec4 team_tint : source_color = vec4(0.0);

void fragment() {
	float stripe = 1.0 - step(.7, COLOR.a);
	vec3 base = COLOR.rgb;
	if (UV.x > 1.0) {
		base = texture(portrait, UV - vec2(1., 0.)).rgb * .91;
	} else if (UV.x > .001) {
		vec3 cloth = texture(fabric, UV).rgb;
		if (UV.y > .5) {
			base = mix(COLOR.rgb * .56, cloth * .80, .70);
		} else if (UV.x < .5) {
			if (nylon) {
				base = mix(base, cloth, .55);
			} else {
				base *= clamp(cloth * vec3(24., 8.4, 8.7) + vec3(.26,.16,.16), vec3(.29), vec3(1.47));
			}
		} else {
			base = mix(COLOR.rgb * .67,cloth * 1.04, .50);
		}
	}
	ALBEDO = mix(base, team_tint.rgb, stripe * team_tint.a);
	// Dual ink highlights preserve the silhouette in a shadowed alley.
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(.51,.84,edge);
	float warm = smoothstep(-.22,.4,NORMAL.x + .42 * NORMAL.y);
	vec3 rim_ink = mix(vec3(.016,.32,.39), vec3(.95,.36,.07), warm);
	EMISSION = ALBEDO * (vec3(.18,.15,.13) + .12 * stripe);
	EMISSION += rim_ink * (rim * .47 + edge * .032) * smoothstep(-.8,.46,NORMAL.y+.46);
	ROUGHNESS = .91;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float shade = mix(.15, .52, smoothstep(.09,.25,n)) + .26*smoothstep(.32,.96,n);
	DIFFUSE_LIGHT += shade * ATTENUATION * LIGHT_COLOR / PI;
}
