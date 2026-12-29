shader_type canvas_item;
render_mode unshaded;

uniform sampler2D harbor : source_color, filter_linear_mipmap, repeat_disable;
uniform float drift = 0.;
uniform float seam = 480.;

void fragment() {
	vec2 px = SCREEN_UV / SCREEN_PIXEL_SIZE;
	float scale = max(.01,min(1./(1280.*SCREEN_PIXEL_SIZE.x),1./(720.*SCREEN_PIXEL_SIZE.y)));
	vec2 p = (px - .5 / SCREEN_PIXEL_SIZE)/scale + vec2(640.,360.);
	// A lightning-shaped tear in the dark page reveals the harbour.
	float border = seam - .19 * (p.y - 360.);
	border += 38. * smoothstep(334.,367.,p.y) - 16. * smoothstep(545.,559.,p.y);
	float edge = p.x - border;
	vec2 tile = vec2(p.x+.5*p.y,p.y-.5*p.x)/8.;
	float dot_size = length(fract(tile)-.5);
	float dots = 1.-smoothstep(.2,.32,dot_size);
	float grain = fract(52.982 * fract(dot(floor(px),vec2(.06711,.00584))))-.5;
	vec3 paper = mix(vec3(.052,.051,.16),vec3(.122,.091,.29),(1.-smoothstep(0.,700.,p.y)));
	paper += vec3(.028,.033,.092)*smoothstep(220.,460.,p.x);
	paper += dots * (.9-smoothstep(0.,170.,abs(edge+69.))) * vec3(.044,.061,.13);
	float angle = p.x + p.y*.74;
	paper += vec3(.04,.036,.09)*(1.-smoothstep(0.,2.,abs(angle-438.)));
	paper += vec3(.04,.031,.11)*(1.-smoothstep(37.,39.,abs(angle-105.)));
	float time = TIME*drift;
	vec2 coord = (p - vec2(228.,-2.))/vec2(1320.,742.);
	coord.x += .008*sin(time*3.);
	vec3 bay = texture(harbor, coord).rgb;
	vec2 sun = p - vec2(898.,411.);
	float r = length(sun);
	float spoke = fract(atan(sun.y,sun.x)*3.82 + time*.3);
	float light = smoothstep(.81,.86,spoke);
	vec3 poster = mix(bay,vec3(.024,.65,.90),.18 + .31*(1.-smoothstep(105.,400.,p.y)));
	poster += (1.-smoothstep(310.,603.,p.y)) * vec3(.19,.17,.085)*light;
	vec3 gold = mix(vec3(1.,.52,.035), vec3(1.,.878,.17),(1.-smoothstep(84.,354.,r)));
	gold -= dots*vec3(.0,.095,.05)*smoothstep(140.,355.,r);
	poster = mix(poster, vec3(1.,.977,.829), 1.-smoothstep(352.,354.,r));
	poster = mix(poster, gold, 1.-smoothstep(341.,343.,r));
	poster += vec3(.8,.69,.28)*(1.-smoothstep(.5,2.,abs(r-368.)));
	vec3 c = mix(paper,poster,smoothstep(-1.,1.,edge));
	if (edge > -19. && edge < -9.) c=vec3(.135,.31,.83);
	if (edge > -8. && edge < -3.) c=vec3(.14,.92,.87);
	if (edge > 2. && edge < 7.) c=vec3(1.,.97,.87);
	if (edge > 8. && edge < 26. && p.y>338.) c=vec3(1.,.24,.138);
	COLOR = vec4(c+grain*.026,1.);
}
