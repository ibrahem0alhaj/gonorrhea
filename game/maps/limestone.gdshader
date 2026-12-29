shader_type spatial;
render_mode diffuse_toon, specular_schlick_ggx;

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

#include "res://maps/street_ink.gdshaderinc"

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

// Chipped limestone courses use large shapes, a shadow keyline and a sunlit lip.
// The original relief breaks the painted shapes without dominating the surface.
vec3 dressed_stone(vec3 base, vec2 face, vec3 tint, bool floor_tile) {
	vec2 size = floor_tile ? vec2(1.76,1.04) : vec2(1.15,.51);
	vec2 cell = face / size;
	vec2 fw = fwidth(face);
	float aa = max(.0005, max(fw.x,fw.y)*.49);
	cell.x += floor(cell.y)*.5;
	float key = ink_seed(floor(cell));
	vec2 local = (fract(cell) - .5) * size;
	vec2 edge = size * .5 - abs(local);
	float d = edge.x + edge.y;
	float chip = (.015 + .083*key) * (floor_tile ? 1.35 : 1.);
	float corner = 1. - smoothstep(chip-aa, chip+aa, d);
	float value = dot(tint, vec3(.27,.6,.13));
	vec3 warm = base * vec3(1.19, .97, .82);
	vec3 violet = base * vec3(.96, .78, 1.03);
	vec3 paint = mix(warm, violet, step(.72,key)*.59);
	paint *= .92 + .105*smoothstep(.18,.27,key) + .067*smoothstep(1.,1.23,value);
	float visible = 1. - smoothstep(.024,.11,aa);
	float chip_shadow = smoothstep(.53,.71,value + .12 * key);
	paint = mix(paint, paint*vec3(.70,.64,.85), (1.-chip_shadow)*visible*.46);
	float slash = abs(local.y + .27*local.x - .125 + .16*key);
	float length_mask = 1. - smoothstep(.03, .22,abs(local.x+.36-.67*key));
	paint += vec3(.19,.125,.075) * length_mask * stroke(slash,.012,aa) * step(.64,key);
	paint = edge_pair(paint, edge, floor_tile ? .011 : .010, aa, floor_tile ? .49 : .66);
	return mix(paint, vec3(.13,.061,.122), .62 * visible * corner);
}

// Each glazed indigo/turquoise tile carries one part of a repeating star.
vec3 ceramics(vec3 base, vec2 face) {
	vec2 tile = face * 2.75;
	vec2 f = fwidth(tile);
	float aa = max(.001, .55 * max(f.x,f.y));
	vec2 p = abs(fract(tile)-.5);
	float diamond = p.x+p.y;
	float print_mask = 1. - smoothstep(.083,.32,aa);
	float odd = mod(dot(floor(tile), vec2(1.)), 2.);
	vec3 enamel = base * mix(vec3(.62,.57,1.),vec3(.63,1.17,1.19),odd);
	float star = stroke(min(max(p.x,p.y),diamond*.7071)-.31,.027,aa);
	vec3 trim = mix(vec3(.06,.67,.72), vec3(.97,.73,.31), odd);
	enamel = mix(enamel, trim, (.59*star + .75*(1.-smoothstep(.06,.12,diamond)))*print_mask);
	return edge_pair(enamel, .5-p, .021, aa, .82);
}

void fragment() {
	vec3 pigment = pow(COLOR.rgb, vec3(2.2));
	float finish = UV.x;
	vec2 uv = planar;
	float roughness = .84;
	vec2 bump = vec2(0.);
	vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL,0.)).xyz;
	pigment = cel_facet(pigment, world_normal, planar);
	if (finish > .5 && finish < 1.5) {
		uv *= .254;
		vec3 tint = texture(block_color,uv).rgb / vec3(.46,.353,.25);
		pigment = dressed_stone(pigment,planar,tint,false);
		bump = (texture(block_normal,uv).rg * 2. - 1.) * .21;
	} else if (finish > 1.5 && finish < 2.5) {
		uv *= .181;
		vec3 tint = texture(paving_color,uv).rgb / vec3(.245,.199,.149);
		pigment = dressed_stone(pigment,planar,tint,true);
		bump = (texture(paving_normal,uv).rg * 2. - 1.) * .14;
		roughness = .72;
	} else if (finish > 2.5 && finish < 3.5) {
		uv *= vec2(.79,.49);
		vec3 grain = texture(wood_color, uv).rgb / vec3(.151,.128,.099);
		pigment = cut_wood(pigment,planar,grain);
		bump = (texture(wood_normal,uv).rg * 2. - 1.) * .19;
		roughness = .55;
	} else if (finish > 3.5 && finish < 4.5) {
		uv *= .315;
		vec3 paste = texture(stucco_color,uv).rgb / vec3(.167,.101,.042);
		float fleck = smoothstep(.64,.75,dot(paste,vec3(.25,.62,.13)));
		pigment *= mix(vec3(.82,.71,.79),vec3(1.1,.95,.92),fleck);
		bump = (texture(stucco_normal,uv).rg * 2. - 1.) * .17;
	} else if (finish > 4.5 && finish < 5.5) {
		pigment = ceramics(pigment,planar);
		roughness = .32;
	}
	if (finish > .5 && finish < 4.5) {
		float foot = (1. - smoothstep(.03,.57,abs(world.y))) * (1. - abs(world_normal.y));
		pigment *= mix(vec3(1.),vec3(.54,.53,.73),foot);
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
