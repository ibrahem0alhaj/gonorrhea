shader_type spatial;
render_mode unshaded;

uniform vec4 base_color : source_color;
uniform int module_kind = 0;
varying vec3 local_position;
varying vec3 face_normal;

void vertex() {
	local_position = VERTEX;
	face_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 p = local_position;
	float facing = dot(normalize(face_normal), normalize(vec3(-0.45, 1.0, -0.30)));
	float band = facing > 0.65 ? 1.14 : (facing > 0.0 ? 0.91 : 0.68);
	vec3 color = base_color.rgb;
	if (module_kind == 0) {
		vec2 tile = abs(fract((p.xz + 0.5) * 0.5) - 0.5);
		color *= max(tile.x, tile.y) > 0.491 ? 0.86 : 1.0;
	} else if (module_kind == 1) {
		color *= p.y < -0.9 ? 0.58 : 1.0;
		if (abs(p.y - 0.82) < 0.08) {
			color = vec3(0.83, 0.66, 0.39);
		}
	} else if (module_kind == 2) {
		color *= p.y < -0.8 ? 0.56 : 1.0;
		if (abs(p.y - 0.54) < 0.11) {
			color = vec3(0.90, 0.86, 0.68);
		}
	} else {
		float fascia = module_kind == 3 ? 0.75 : 0.48;
		if (p.y > fascia) {
			float stripe = step(0.5, fract((p.x + p.z) * 0.92));
			color = mix(color, vec3(0.87, 0.78, 0.58), stripe * 0.72 + 0.14);
		} else if (p.y > fascia - 0.17) {
			color = vec3(0.76, 0.71, 0.58);
		} else if (p.y > -0.43) {
			color *= 0.50;
		}
	}
	ALBEDO = color * band;
}
