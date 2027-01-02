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
uniform float progress = -1.;
uniform float charge = -1.;
uniform vec4 progress_ink : source_color;

const int BRACKETS = 0;
const int CROSS = 1;
const int DOT = 2;
const int ARCS = 3;
const int SPLIT_RING = 4;
const int CARDS = 5;
const int SKEWER = 6;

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

// A clockwise stroke from twelve to six on the sight's right edge.
// Outside the sweep, measure to the nearer endpoint for rounded caps.
float right_arc(vec2 p, float radius, vec2 end) {
	if (p.x >= 0. && p.y * end.x <= p.x * end.y) {
		return abs(length(p) - radius);
	}
	return min(length(p + vec2(0.,radius)),length(p - end * radius));
}

void fragment() {
	vec2 p = (UV - 0.5) * extent;
	float feather = max(0.4, 0.82 * fwidth(p.x));
	vec2 q = p / sight_scale;
	float opening = healing ? max(gap, 6.4) : gap;
	float d = healing ? cross_strokes(q, 0.0, 3.2) - 1.1 : length(q) - (shape == DOT ? 2.05 : 1.35);
	float rim = healing ? 4.3 : 2.05;
	if (shape == SKEWER) {
		// Two small skewer points frame the lane without covering its centre.
		vec2 side = abs(q) - vec2(opening, 0.);
		vec2 tip = vec2(side.x + side.y, side.x - side.y) * 0.70710678;
		rim = opening + 5.1;
		d = min(d, stroke(tip, 0., 4.6) - .95);
	} else if (shape == CARDS) {
		// Three rounded tips above a clear center echo the fan in his hand.
		rim = opening + 4.15;
		vec2 side = vec2(abs(q.x), -q.y);
		vec2 wing = vec2(dot(side, vec2(.7071,.7071)), dot(side, vec2(-.7071,.7071)));
		d = min(d, min(stroke(side.yx, opening, opening+3.2), stroke(wing, opening, opening+2.6))-.95);
	} else if (shape == SPLIT_RING) {
		rim = opening + 1.8;
		vec2 folded = abs(q);
		float arc = abs(length(q) - opening - .92);
		d = min(d, max(arc, min(folded.x,folded.y) * -1. + 2.6) - .85);
	} else if (shape == ARCS) {
		rim = opening + 2.98;
		d = min(d, brackets(q.yx, vec2(0.47, 0.88267), opening + 2.1) - 0.88);
	} else if (shape == BRACKETS) {
		rim = opening + 1.92;
		d = min(d, brackets(q, vec2(0.7518, 0.65938), opening + 1.0) - 0.92);
	} else if (shape == CROSS) {
		rim = opening + 5.07;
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
	if (progress >= 0.) {
		float radius = rim * sight_scale + 3.9;
		float half_width = .79 * max(1.,sight_scale);
		float track = right_arc(p,radius,vec2(0.,1.));
		vec4 meter = brush(track - half_width,feather,vec3(.34,.37,.46));
		if (progress > 0.) {
			float angle = PI * min(progress,1.);
			float sweep = right_arc(p,radius,vec2(sin(angle),-cos(angle)));
			vec4 fill = brush(sweep - half_width,feather,progress_ink.rgb);
			meter = fill + meter * (1. - fill.a);
		}
		mark += meter * (1. - mark.a);
	}
	// Keep the charge visible in Cross and Dot modes, separate from the reload arc.
	if (charge >= 0.) {
		float size = max(1., sight_scale);
		vec2 bar = vec2(abs(p.x), p.y - 13. * size);
		float width = 10. * size;
		float weight = 1.15 * size;
		vec4 meter = brush(stroke(bar, 0., width) - weight, feather, vec3(.28,.31,.4));
		vec3 heat = mix(progress_ink.rgb, vec3(1.,.91,.68), step(1., charge));
		vec4 fill = brush(stroke(bar, 0., width * min(charge, 1.)) - weight, feather, heat);
		meter = fill + meter * (1. - fill.a);
		mark += meter * (1. - mark.a);
	}
	if (hit_radius > 0.0) {
		float hit = cross_strokes(diagonal, hit_radius, hit_radius + 5.0) - 1.07;
		vec4 flash = brush(hit, feather, hit_tint.rgb);
		mark = flash + mark * (1.0 - flash.a);
	}
	COLOR = mark * COLOR.a;
}
