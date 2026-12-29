shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform vec3 ink : source_color = vec3(1., .68, .12);
uniform float power : hint_range(0., 1.) = 1.;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= size;
}

void fragment() {
	vec2 p = UV*2.0 - 1.0;
	float radius = length(p);
	float rays = max(0., 1.0 - sqrt(abs(p.x))*1.18 - sqrt(abs(p.y))*.99);
	float ring = 1.0 - smoothstep(.0,.015,abs(radius - .38));
	float core = 1. - smoothstep(.0,.21,radius);
	float mist = pow(max(0., 1.-radius), 3.);
	ALBEDO = ink + core * 1.3;
	ALPHA = power * min(1., 4.5*rays + .42*mist + .37*ring + core);
}
