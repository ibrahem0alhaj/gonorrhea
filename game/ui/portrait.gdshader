shader_type canvas_item;
render_mode unshaded;

// The same transparent studio portraits as the lobby, cropped to the face.
// Let the shoulders and rim dissolve into the scene instead of drawing a tile.
uniform bool heavy;
uniform bool runner;
uniform bool square_portrait;
uniform vec4 accent : source_color;
void fragment() {
	vec2 p = UV - .5;
	vec2 head = heavy ? vec2(.546,.218) : vec2(.516,.195);
	vec2 uv = head + p * vec2(.370,.3083);
	uv.x = (uv.x + float(heavy)) * .5;
	if (square_portrait) {
		uv = UV;
	} else if (runner) {
		uv = vec2(.523,.139) + p * vec2(.535,.388);
	}
	vec4 art = texture(TEXTURE,uv);
	float r = length(p);
	float halo = (1. - smoothstep(.30,.50,r)) * .85;
	float rim = smoothstep(.407,.43,r) * (1. - smoothstep(.43,.45,r));
	vec3 back = mix(vec3(.035,.04,.107),accent.rgb,.42+.58*rim);
	vec3 paint = mix(back,art.rgb,art.a);
	float feather = (1. - smoothstep(.39,.50,r)) * (1. - smoothstep(.68,.98,UV.y));
	COLOR = vec4(paint,max(art.a,max(halo,rim)) * feather);
}
