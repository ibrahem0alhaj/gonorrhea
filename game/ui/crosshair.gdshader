shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Distances are in 720p layout pixels. The derivative keeps the transition
// close to one physical pixel, even between display and crosshair scales.
uniform float extent;
uniform float sight_scale = 1.0;
uniform float gap = 6.5;
uniform int shape;
uniform bool healing;
uniform bool blocked;
uniform bool out_of_range;
uniform float hit_radius;
uniform vec4 hit_tint : source_color;

const int BRACKETS = 0;
const int CROSS = 1;
const int DOT = 2;
const int ARCS = 3;

float stroke(vec2 p, float start, float end) {
	return length(vec2(p.x - clamp(p.x, start, end), p.y));
}

// Fold the four quadrants onto a single stroke with round caps.
float cross_strokes(vec2 p, float start, float end) {
	vec2 q = abs(p);
	return stroke(vec2(max(q.x, q.y), min(q.x, q.y)), start, end);
}

// The endpoint is a unit vector. Beyond it the arc ends in a round cap.
float brackets(vec2 p, vec2 tip, float radius) {
	vec2 q = abs(p);
	return q.y * tip.x < q.x * tip.y ? abs(length(p) - radius) : length(q - tip * radius);
}

vec4 brush(float distance_to_edge, float feather, vec3 tint) {
	float light = 0.96 * (1.0 - smoothstep(-feather, feather, distance_to_edge));
	float shade = 0.68 * (1.0 - smoothstep(0.04, 1.45 + feather, distance_to_edge)) * (1.0 - light);
	return vec4(tint * light + vec3(0.023, 0.024, 0.08) * shade, light + shade);
}

void fragment() {
	vec2 p = (UV - 0.5) * extent;
	float feather = max(0.4, 0.82 * fwidth(p.x));
	vec2 q = p / sight_scale;
	float opening = healing ? max(gap, 6.4) : gap;
	float d = healing ? cross_strokes(q, 0.0, 3.2) - 1.1 : length(q) - (shape == DOT ? 2.05 : 1.35);
	if (shape == ARCS) {
		d = min(d, brackets(q.yx, vec2(0.47, 0.88267), opening + 2.1) - 0.88);
	} else if (shape == BRACKETS) {
		d = min(d, brackets(q, vec2(0.7518, 0.65938), opening + 1.0) - 0.92);
	} else if (shape == CROSS) {
		d = min(d, cross_strokes(q, opening, opening + 4.2) - 0.87);
	}

	d *= sight_scale;
	vec2 diagonal = vec2(p.x - p.y, p.x + p.y) * 0.70710678;
	if (blocked) {
		d = min(d, stroke(diagonal, -13.0, 13.0) - 1.05);
	} else if (out_of_range) {
		d = min(d, stroke(p, -3.2, 3.2) - 0.68);
	}
	vec4 mark = brush(d, feather, COLOR.rgb);
	if (hit_radius > 0.0) {
		float hit = cross_strokes(diagonal, hit_radius, hit_radius + 5.0) - 1.07;
		vec4 flash = brush(hit, feather, hit_tint.rgb);
		mark = flash + mark * (1.0 - flash.a);
	}
	COLOR = mark * COLOR.a;
}
