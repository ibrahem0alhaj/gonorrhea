// Surface printing in metres. Filter narrow marks before the camera's edge pass.
// The local ink layer is lit by the actual arena lights, including their shadows.
float ink_seed(vec2 cell) {
	vec3 v = fract(cell.xyx * vec3(.1031, .1030, .0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float stroke(float d, float half_width, float aa) {
	return (1. - smoothstep(half_width - aa, half_width + aa, abs(d)))
		* min(1., 1.7 * half_width / aa);
}

// A painted light edge next to an indigo seam. Specify the distance to the
// centre line in metres to give long and short panels the same pen weight.
vec3 edge_pair(vec3 base, vec2 distance_to_edge, float width, float aa, float contrast) {
	float d = min(distance_to_edge.x, distance_to_edge.y);
	float line = stroke(d, width, aa);
	float lip = stroke(distance_to_edge.y - width * 2.15, width * 1.12, aa);
	vec3 bevel = mix(base, vec3(1., .94, .74), lip * contrast * .57);
	return mix(bevel, vec3(.028, .016, .076), line * contrast);
}

// A small, rotated halftone screen. Fade out the entire screen when a dot
// approaches a pixel so the hatch doesn't sparkle on distant walls.
float print_dots(vec2 face) {
	vec2 screen = vec2(face.x + face.y, face.y - face.x) * 9.;
	vec2 delta = fwidth(screen);
	float aa = max(.001, max(delta.x, delta.y));
	float d = length(fract(screen) - .5);
	return (1. - smoothstep(.209 - aa*.38, .238 + aa*.38, d))
		* (1. - smoothstep(.20, .57, aa));
}

vec3 cel_facet(vec3 base, vec3 normal, vec2 face) {
	// Paint a cool return on side planes and a lighter cap on horizontal forms.
	// Light and AO continue to modulate both colors during the day/night cycle.
	float side = 1. - smoothstep(-.18, .24, dot(normal, vec3(.61, .69, .39)));
	float overhang = 1. - smoothstep(-.62, -.29, normal.y);
	float dots = print_dots(face);
	vec3 shade = base * vec3(.58,.63,.93) + vec3(.008,.003,.035);
	base = mix(base, shade, side * (.71 + .27*dots));
	return mix(base, base * vec3(.63,.56,.91) + vec3(.009,.005,.022), overhang);
}

// Short tapered strikes following the grain with occasional split brush ends.
vec3 cut_wood(vec3 base, vec2 face, vec3 grain) {
	vec2 board = face / vec2(.37, 2.8);
	float aa = max(.0005, fwidth(face.x) * .64);
	float id = ink_seed(vec2(floor(board.x), 19.));
	vec2 p = vec2(fract(board.x), fract(board.y + id));
	float split = abs(p.y-.54);
	float bend = abs(p.x - .5 + .115 * split);
	float streak = stroke(bend - .15 - .22*split, .028, aa/.37);
	float flash = stroke(bend - .09 - .22*split, .013, aa/.37);
	float grain_cut = smoothstep(.67, .78, dot(grain,vec3(.28,.62,.1)));
	base *= vec3(1.14,.87,.92) * (.66 + .21*id + .22*grain_cut);
	base *= 1. - streak * .28 * (1. - smoothstep(.17,.46,split));
	base += vec3(.18,.082,.035) * flash * step(split,.26);
	return edge_pair(base, vec2(min(p.x,1.-p.x)*.37,1.), .006, aa, .49);
}
