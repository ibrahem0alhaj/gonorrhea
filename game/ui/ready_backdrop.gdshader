shader_type canvas_item;
render_mode unshaded;

// Put the selected arena behind the stage. Soft focus and halftone ink keep the
// faces and player tags legible against windows, walls and bright sky.
void fragment() {
	vec2 p = (UV - .5) * vec2(1280.,540.);
	vec2 uv = vec2(UV.x, UV.y*.75 + .05);
	vec3 photo = texture(TEXTURE,uv).rgb * .2;
	for(int i=0;i<8;i++) {
		float a = float(i)*.785398;
		photo += texture(TEXTURE,uv + vec2(cos(a),sin(a))*vec2(.002,.00356)).rgb*.1;
	}
	vec3 ink = vec3(.059,.060,.166);
	float light = 1. - smoothstep(0.,.56,abs(UV.x-.5));
	vec3 wall = mix(ink, photo, .48 + .17 * light);
	wall += vec3(.025,.032,.146)*light;
	float dots = 1.-smoothstep(.185,.32,length(fract((p + vec2(.5*p.y,-.5*p.x))/8.)-.5));
	wall *= 1.-dots*.16;
	// A low stage with receding lines, lit by the scene above it.
	float h = UV.y-.61;
	float z = max(.08,h+.08);
	vec2 line = abs(fract(vec2(p.x/(510.*z),.45/z))-.5);
	float grid = 1.-smoothstep(.001,.009,min(line.x,line.y));
	vec3 floor_ink = mix(vec3(.13,.145,.32),ink,smoothstep(.0,.36,h));
	floor_ink += vec3(.075,.096,.144) * grid * smoothstep(.0,.09,h);
	floor_ink += vec3(.04,.08,.15)*light*(1.-smoothstep(-.01,.25,h));
	wall = mix(wall, floor_ink, smoothstep(-.018,.06,h));
	wall *= 1. - .3*smoothstep(.6,1.,length(p/vec2(670.,310.)));
	COLOR = vec4(wall,1.);
}
