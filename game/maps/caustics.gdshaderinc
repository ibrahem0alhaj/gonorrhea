// Two refracting wave trains trace narrow, winding bands of focused light.
// Sample in metres so the shore, masonry and water features have stable scale.
float caustic_light(vec2 p, float t) {
	p += .19 * vec2(sin(p.y * 2.1 + t), cos(p.x * 1.88 - t));
	vec3 wave = vec3(p.x, p.y, (p.y - p.x) * .69);
	wave += .42 * sin(wave.zxy * 2.3 + t * vec3(.53,-.77,.84));
	vec3 lines = abs(sin(wave * 3.2 + vec3(.36,-.52,-.28) * t));
	float focus = min(lines.x + .29 * lines.z, min(lines.y + .24 * lines.x, lines.z + .27 * lines.y));
	float footprint = max(fwidth(p.x),fwidth(p.y));
	return (1. - smoothstep(.014,.29 + min(.16,footprint * 2.),focus))
		* (1. - smoothstep(.08,.33,footprint));
}
