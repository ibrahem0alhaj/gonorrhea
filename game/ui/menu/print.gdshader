shader_type canvas_item;
render_mode unshaded;

// The diagonal follows the gap between the menu and the cast at each aspect ratio.
uniform float seam = 490.0;
uniform float drift = 0.0;

void fragment() {
	vec2 pixel = SCREEN_UV / SCREEN_PIXEL_SIZE;
	float scale = max(0.5, 1.0 / (720.0 * SCREEN_PIXEL_SIZE.y));
	float edge = (pixel.x - seam + (SCREEN_UV.y - 0.5) * 255.0 * scale) / scale;

	// A coarse two-ink halftone, with a little paper grain at screen resolution.
	vec2 paper = pixel / (8.0 * scale);
	paper.x += 0.5 * mod(floor(paper.y), 2.0);
	float dot_size = length(fract(paper) - 0.5);
	float dots = 1.0 - smoothstep(0.16, 0.26, dot_size);
	float grain = fract(52.982 * fract(dot(floor(pixel), vec2(0.06711, 0.00584)))) - 0.5;

	float corner = smoothstep(0.57, 1.04, SCREEN_UV.y - SCREEN_UV.x * 0.75);
	vec3 ink = mix(vec3(0.082, 0.063, 0.163), vec3(0.165, 0.115, 0.245), SCREEN_UV.y);
	ink += dots * max(corner, smoothstep(-142.0, -15.0, edge)) * vec3(0.083, 0.053, 0.10);

	vec2 ray = (pixel - vec2(seam, 0.0)) / scale - vec2(420.0, 410.0);
	float rays = step(0.5, fract(atan(ray.y, ray.x) * 3.5 + TIME * drift));
	vec3 gold = mix(vec3(1.0, 0.79, 0.25), vec3(1.0, 0.56, 0.18), SCREEN_UV.y);
	gold += rays * vec3(0.0, 0.046, 0.064);
	gold -= dots * vec3(0.0, 0.068, 0.12);

	vec3 color = mix(ink, gold, smoothstep(0.0, 1.0, edge));
	COLOR = vec4(color + grain * 0.049, 1.0);
}
