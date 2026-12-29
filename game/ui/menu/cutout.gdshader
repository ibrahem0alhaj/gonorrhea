shader_type canvas_item;
render_mode unshaded;

// Offset print and paper border around a single half of the two-hero atlas.
uniform float side = 0.;
uniform float stroke = .007;

void fragment() {
	vec2 p = vec2(.5*(UV.x+side),UV.y);
	vec4 art = texture(TEXTURE, p);
	float paper = 0.;
	float shade = 0.;
	for (int i = 0; i < 10; i++) {
		float theta = float(i)*.62831853;
		vec2 step_uv = vec2(cos(theta)*.5,sin(theta))*stroke;
		vec2 inside = p + step_uv;
		vec2 outside = p-vec2(.007,.015) + step_uv*1.7;
		inside.x = clamp(inside.x,side*.5+.0006,side*.5+.4994);
		outside.x = clamp(outside.x,side*.5+.0006,side*.5+.4994);
		paper = max(paper,texture(TEXTURE,inside).a);
		shade = max(shade,texture(TEXTURE,outside).a);
	}
	vec3 under = mix(vec3(.067,.039,.18),vec3(1.,.975,.84),paper);
	COLOR = vec4(mix(under,art.rgb,art.a),max(art.a,max(paper,shade)));
}
