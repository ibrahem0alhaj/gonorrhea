shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;

void vertex() {
	// Taper the outline in close-up and cap its world thickness at a distance.
	float d = abs((MODELVIEW_MATRIX * vec4(VERTEX, 1.)).z);
	VERTEX += NORMAL * clamp(d * .002, .0013, .0065);
}
void fragment() {
	ALBEDO = vec3(.015, .009, .025);
}
