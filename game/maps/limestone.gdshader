shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://maps/caustics.gdshaderinc"

uniform sampler2D paving_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D block_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D block_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stucco_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stucco_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

instance uniform float night = 0.0;

varying vec3 world;
varying vec2 planar;

void vertex() {
	if (UV.x > 8.5) {
		// Lantern glass is stationary.
	} else if (UV.x > 7.5) {
		float breeze = sin(TIME * .94 + VERTEX.x * .65 + VERTEX.y * .38 + VERTEX.z * .31);
		VERTEX.xz += vec2(.07, .035) * breeze;
		VERTEX.y += .05 * sin(TIME * 1.91 + VERTEX.z * .67);
	} else if (UV.x > 6.5) {
		float drift = TIME * .16 + VERTEX.z * .017;
		VERTEX.xz += vec2(cos(drift), sin(drift)) * 18.;
		VERTEX.y += sin(TIME * .74 + VERTEX.x * .23) * 1.25;
	} else if (UV.x > 5.5) {
		float wave = sin(TIME * 2.65 + VERTEX.x * 1.1 + VERTEX.z * 1.5);
		VERTEX.xz += vec2(.085, .084) * wave;
		VERTEX.y += .064 * wave;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = abs(MODEL_NORMAL_MATRIX * NORMAL);
	planar = face.y > .65 ? world.xz : vec2(face.x > .65 ? world.z : world.x, -world.y);
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031, .1030, .0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

// Derive a tangent frame from the projected coordinates. The two axes can
// be mirrored independently on opposing walls and on the sides of ramps.
vec3 perturb(vec3 n, vec3 pos, vec2 uv, vec2 relief) {
	vec3 u = cross(dFdy(pos), n);
	vec3 v = cross(n, dFdx(pos));
	vec3 t = u * dFdx(uv).x + v * dFdy(uv).x;
	vec3 b = u * dFdx(uv).y + v * dFdy(uv).y;
	float s = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
	return normalize(n + (t * relief.x - b * relief.y) * s);
}

void fragment() {
	vec3 pigment = pow(COLOR.rgb, vec3(2.2));
	float finish = UV.x;
	vec2 uv = planar;
	float roughness = .84;
	vec2 bump = vec2(0.);
	vec3 tint = vec3(1.);
	float blend = .0;
	if (finish > .5 && finish < 1.5) {
		uv *= .254;
		tint = texture(block_color, uv).rgb / vec3(.46, .353, .25);
		bump = (texture(block_normal, uv).rg * 2. - 1.) * .73;
		blend = .63;
	} else if (finish > 1.5 && finish < 2.5) {
		uv *= .181;
		tint = texture(paving_color, uv).rgb / vec3(.245, .199, .149);
		bump = (texture(paving_normal, uv).rg * 2. - 1.) * .77;
		blend = .65;
		roughness = .74;
	} else if (finish > 2.5 && finish < 3.5) {
		uv *= vec2(.79, .49);
		tint = texture(wood_color, uv).rgb / vec3(.151, .128, .099);
		bump = (texture(wood_normal, uv).rg * 2. - 1.) * .53;
		blend = .64;
		roughness = .66;
	} else if (finish > 3.5 && finish < 4.5) {
		uv *= .315;
		tint = texture(stucco_color, uv).rgb / vec3(.167, .101, .042);
		bump = (texture(stucco_normal, uv).rg * 2. - 1.) * .72;
		blend = .57;
	} else if (finish > 4.5 && finish < 5.5) {
		uv *= 5.;
		vec2 tile = fract(uv) - .5;
		vec2 aa = max(fwidth(uv), vec2(.0001));
		float tile_lod = 1. - smoothstep(.18, .72, max(aa.x, aa.y));
		vec2 border = smoothstep(.47 - aa * .48, .49 + aa * .48, abs(tile));
		float glaze = (hash(floor(uv)) - .5) * .34;
		float pattern = mod(dot(floor(uv),vec2(1.)),2.);
		pigment = mix(pigment, vec3(.96, .83, .56), .12 * mix(.5, pattern, tile_lod));
		pigment *= 1. + (glaze - max(border.x,border.y) * .55) * tile_lod;
		bump = vec2(1.,-1.) * tile * border * tile_lod * .48;
		roughness = .37;
	}
	if (finish > .5 && finish < 4.5) {
		// Keep the team palette visible in bright sun and preserve the stone grain.
		float grain = dot(tint, vec3(.3,.6,.1));
		tint = mix(vec3(grain), tint, .55);
		float foot = max(0., 1. - abs(world.y) * 1.85);
		pigment *= mix(vec3(1.), clamp(tint, vec3(.26), vec3(1.64)), blend);
		pigment *= 1. - .135 * foot * (1. - abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y));
	}
	NORMAL = perturb(NORMAL, VERTEX, uv, bump);
	ALBEDO = pigment;
	// Cloth, palm fronds and translucent lantern shades diffuse backlight.
	bool cloth = abs(finish - 6.) < .5;
	bool leaf = abs(finish - 8.) < .5;
	bool lamp = abs(finish - 9.) < .5;
	SSS_STRENGTH = leaf ? .42 : (cloth || lamp ? .21 : 0.);
	float fresnel = pow(1. - clamp(dot(NORMAL,VIEW),0.,1.),3.6);
	RIM = (leaf || cloth ? .42 : .12) * fresnel;
	RIM_TINT = .46;
	if (finish > 10.5) {
		EMISSION = pigment * 4.2;
	} else if (finish > 9.5) {
		EMISSION = vec3(.74, .315, .088) * night;
	} else if (finish > 8.5) {
		EMISSION = pigment * mix(vec3(1.65,1.4,.98), vec3(4.2,2.9,1.5),night);
	}
	if (world.z > 38. && world.y < -.71 && world.y > -2.82) {
		// Bounce the light into the hull and pilings close to the water.
		// Keep the deck cargo and distant sails clear.
		float height = 1. - smoothstep(-2.41,-.71,world.y);
		vec2 plane = vec2(world.x + world.z*.49,world.y + world.z*.36);
		float caustic = caustic_light(plane*1.32,TIME*.81);
		EMISSION += vec3(.051,.181,.194)*caustic*height*mix(1.,.4,night);
	}
	ROUGHNESS = roughness;
	SPECULAR = .23;
	// Keep the skyline in the same haze as the sky.
	FOG = vec4(mix(vec3(.98,.735,.53), vec3(.12,.12,.265), night), smoothstep(73., 185., length(VERTEX)) * .81);
}
