shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://maps/optics.gdshaderinc"
#include "res://maps/caustics.gdshaderinc"

uniform sampler2D oak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terrazzo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool night = false;

varying vec3 world;
varying vec2 planar;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = abs(MODEL_NORMAL_MATRIX * NORMAL);
	planar = n.y > .65 ? world.xz : vec2(n.x > .65 ? world.z : world.x, -world.y);
}

// Filter the joint at a distance so the tile grid never flickers during a slide.
float joint(vec2 p) {
	vec2 w = max(fwidth(p), vec2(.0001));
	vec2 d = abs(fract(p + .5) - .5);
	vec2 seam = 1.0 - smoothstep(vec2(.001), .004 + w * .55, d);
	seam *= clamp(.02 / w, vec2(0.), vec2(1.));
	return max(seam.x, seam.y);
}

void fragment() {
	vec3 ink = pow(COLOR.rgb, vec3(2.2));
	int finish = int(UV.x + .5);
	float fresnel = pow(1. - clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ROUGHNESS = .64;
	SSS_STRENGTH = finish == 8 ? .38 : (finish == 6 || finish == 9 ? .17 : 0.);
	RIM = fresnel * (finish == 5 || finish == 8 || finish == 12 ? .48 : .12);
	RIM_TINT = .44;
	if (finish == 1) {
		float cloud = texture(grain, planar * .14).r;
		float fleck = texture(grain, planar * 2.4).r;
		float seam = joint(planar / vec2(1.8,.9));
		ink *= .88 + cloud * .16 + fleck * .08 - .29 * seam;
		ROUGHNESS = .48 + .22 * seam + .07 * fleck;
	} else if (finish == 2) {
		// Different footing marks each wing even when the room sign is behind you.
		vec3 stone = texture(terrazzo,planar / 12.).rgb / vec3(.255,.158,.10);
		float chips = dot(stone,vec3(.3,.57,.13));
		if (world.z < -12. && world.y < .005) {
			vec2 tile = floor(planar / .90);
			float flip = mod(tile.x + tile.y,2.);
			vec2 weave = mix(planar,planar.yx,flip);
			float yarn = texture(grain,weave*vec2(4.4,.31)).r;
			ink = mix(vec3(.069,.132,.18),vec3(.113,.197,.244),flip*.41 + yarn*.7);
			ink *= (.87 + .13*chips) * (1. - .28 * joint(planar / .90));
			if (abs(fract(world.z / 4.5)-.5) < .034) {
				ink = mix(ink,vec3(.44,.30,.14),.59);
			}
			ROUGHNESS = .94;
		} else if (world.z > 12. && world.y < .005) {
			float band = abs(world.z-17.59);
			ink = mix(vec3(.43,.68,.73),vec3(.12,.46,.53),smoothstep(3.6,3.66,band));
			ink *= .88 + .12 * chips;
			ink *= 1. - .16 * joint(planar / vec2(3.,5.));
			ROUGHNESS = .39;
		} else {
			float seam = joint(planar / 1.5);
			ink *= mix(vec3(1.),clamp(stone,vec3(.38),vec3(1.48)),.43) - .19*seam;
			ROUGHNESS = .26 + .22 * seam;
			if (has_planar_view) {
				vec3 reflection = reflected_scene(SCREEN_UV,1.16);
				float amount = (.09 + .34*fresnel) * (1. - .7*seam);
				ink *= 1. - amount;
				EMISSION = reflection * amount * .87;
			}
			float spill = 1. - smoothstep(.25,2.78,length(vec2(abs(world.x)-14.15,abs(world.z)-2.1)));
			if (spill > .0) {
				EMISSION += vec3(.026,.26,.28) * caustic_light(world.xz*1.64,TIME*.76) * spill;
			}
		}
	} else if (finish == 3) {
		vec3 veneer = texture(oak,planar * vec2(.48,.31)).rgb / vec3(.36,.211,.098);
		ink *= mix(vec3(1.),clamp(veneer,vec3(.4),vec3(1.36)),.68);
		ROUGHNESS = .43;
	} else if (finish == 5) {
		// Satin metal and brass inlays.
		METALLIC = .54;
		ROUGHNESS = .31;
	} else if (finish == 6) {
		ink *= .88 + .24 * texture(grain, planar * 3.).r;
		ROUGHNESS = .92;
	} else if (finish == 9) {
		EMISSION = ink * (night ? 2.5 : 1.3);
	} else if (finish == 10) {
		// Deep recessed glass of the buildings beyond the atrium.
		ROUGHNESS = .17;
		METALLIC = .26;
		if (night && COLOR.r > .65) {
			EMISSION = ink * 1.34;
		}
	} else if (finish == 11) {
		// A single slow pulse travels up the helix.
		float pulse = pow(.5 + .5 * cos(world.y * 1.48 - TIME * 1.2), 6.);
		EMISSION = ink * ((night ? 1.45 : .50) + pulse * 1.45);
	} else if (finish == 12) {
		vec2 p = world.xy * vec2(1.65, .79);
		float stream = texture(grain,p*vec2(.58,.32)+vec2(.0,TIME*.23)).r;
		float light = caustic_light(p + vec2(stream*.29,TIME*.34),TIME*.76);
		ink = mix(vec3(.006,.082,.125),vec3(.03,.56,.62),stream);
		EMISSION = vec3(.055,.74,.83) * (.071 + .34 * light + fresnel * .32);
		ROUGHNESS = .17;
	}
	ALBEDO = ink;
}
