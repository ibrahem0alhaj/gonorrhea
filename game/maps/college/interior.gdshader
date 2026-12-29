shader_type spatial;
render_mode diffuse_toon, specular_schlick_ggx;

#include "res://maps/optics.gdshaderinc"
#include "res://maps/caustics.gdshaderinc"
#include "res://maps/street_ink.gdshaderinc"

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

// Two long slanted bands of reflected light, clipped to the glazing and trim.
float glint(vec2 position) {
	float coord = position.x + position.y * .63;
	float aa = max(.001, fwidth(coord)*.5);
	float slope = (fract(coord / 5.1) - .5) * 5.1;
	return .82*stroke(slope, .17, aa) + stroke(slope + .32, .038, aa);
}

// Large cut panels, with a dark seam on one edge and a light bevel on the other.
vec3 panels(vec3 paint, vec2 p, vec2 size, float deep) {
	vec2 uv = p / size;
	vec2 edge = abs(fract(uv) - .5);
	vec2 fw = fwidth(p);
	float aa = max(.0005, max(fw.x,fw.y)*.45);
	float variation = ink_seed(floor(uv));
	paint *= mix(vec3(.84,.93,1.08),vec3(1.02,.98,.99),step(.32,variation));
	return edge_pair(paint, (.5-edge)*size, .009, aa, deep);
}

void fragment() {
	vec3 ink = pow(COLOR.rgb, vec3(2.2));
	int finish = int(UV.x + .5);
	vec3 face = (INV_VIEW_MATRIX * vec4(NORMAL,0.)).xyz;
	ink = cel_facet(ink,face,planar);
	float fresnel = pow(1. - clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ROUGHNESS = .64;
	SSS_STRENGTH = finish == 8 ? .38 : (finish == 6 || finish == 9 ? .17 : 0.);
	RIM = fresnel * (finish == 5 || finish == 8 || finish == 12 ? .48 : .12);
	RIM_TINT = .44;
	if (finish == 1) {
		ink = panels(ink,planar,vec2(2.4,1.25),.42);
		// Screen-printed corner shade at the base of the walls.
		float skirt = 1. - smoothstep(.26,.29,mod(world.y,4.4));
		ink = mix(ink,vec3(.021,.05,.19),skirt * .67 * (1.-abs(face.y)));
		ROUGHNESS = .46;
	} else if (finish == 2) {
		// Different footing marks each wing even when the room sign is behind you.
		vec3 stone = texture(terrazzo,planar / 12.).rgb / vec3(.255,.158,.10);
		float chips = dot(stone,vec3(.3,.57,.13));
		if (world.y >= .005 && world.y < .04) {
			// Keep the printed ECG inlay crisp over the pale floor.
			ROUGHNESS = .39;
		} else if (world.z < -12. && world.y < .005) {
			vec2 tile = floor(planar / .90);
			float flip = mod(tile.x + tile.y,2.);
			vec2 weave = mix(planar,planar.yx,flip);
			float yarn = texture(grain,weave*vec2(4.4,.31)).r;
			ink = mix(vec3(.025,.04,.14),vec3(.04,.18,.32),flip*.52 + .24*step(.52,yarn));
			ink = panels(ink,planar,vec2(.9),.52);
			if (abs(fract(world.z / 4.5)-.5) < .034) {
				ink = mix(ink,vec3(.97,.31,.045),.84);
			}
			ROUGHNESS = .94;
		} else if (world.z > 12. && world.y < .005) {
			float band = abs(world.z-17.59);
			ink = mix(vec3(.25,.71,.84),vec3(.015,.22,.45),smoothstep(3.6,3.66,band));
			ink = panels(ink,planar,vec2(2.25,1.8),.53);
			ink = mix(ink, vec3(.88,.98,1.),.85 * stroke(band-3.28,.052,max(.001,fwidth(band))));
			ROUGHNESS = .39;
		} else {
			float seam = joint(planar / 1.5);
			ink *= vec3(.76,.89,1.06) * (.94 + .075*smoothstep(.94,1.18,chips));
			ink = panels(ink,planar,vec2(1.5),.54);
			ink += vec3(.12,.15,.14) * glint(planar * .57);
			ROUGHNESS = .26 + .22 * seam;
			if (has_planar_view) {
				vec3 reflection = reflected_scene(SCREEN_UV,1.16);
				float amount = (.14 + .42*fresnel) * (1. - .7*seam);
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
		ink = cut_wood(ink, planar, veneer);
		ROUGHNESS = .43;
	} else if (finish == 5) {
		// Satin metal and brass inlays.
		METALLIC = .54;
		ROUGHNESS = .31;
		ink = mix(ink,vec3(1.,.93,.78),.57*glint(planar));
	} else if (finish == 6) {
		ink *= 1. - .26 * print_dots(planar);
		ROUGHNESS = .92;
	} else if (finish == 9) {
		EMISSION = ink * (night ? 2.5 : 1.3);
	} else if (finish == 10) {
		// Deep recessed glass of the buildings beyond the atrium.
		ink = mix(ink * vec3(.47,.83,1.4),vec3(.34,.76,.98),.44*glint(planar));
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
		ink = mix(vec3(.006,.058,.235),vec3(.0,.53,.69),smoothstep(.36,.44,stream));
		ink += vec3(.29,.61,.62) * smoothstep(.55,.63,stream);
		EMISSION = vec3(.055,.74,.83) * (.071 + .34 * light + fresnel * .32);
		ROUGHNESS = .17;
	}
	ALBEDO = ink;
}
