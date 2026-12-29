shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;

#include "res://maps/optics.gdshaderinc"
#include "res://maps/caustics.gdshaderinc"

uniform sampler2D swell : filter_linear_mipmap, repeat_enable;
// Position, heading and scale of each dhow. The last one leaves a wake.
uniform vec4 fleet[6];
uniform float tide_time;
uniform float sea_level;
uniform bool night = false;
varying vec3 at;
varying vec2 grad;

// Compress the far grid toward the quay so short crests use most vertices.
void vertex() {
	vec2 q = vec2(VERTEX.x / 430., (VERTEX.z + 250.) / 500.);
	vec2 p = vec2(q.x * (103. + 327. * q.x * q.x), 39.8 + q.y * (58. + 442. * q.y * q.y));
	vec3 phase = vec3(dot(p,vec2(.29,.67)) + tide_time * 1.21, dot(p,vec2(-.37,.31)) + tide_time * 1.04,
		dot(p,vec2(.63,-.26)) - tide_time * 1.48);
	vec3 amp = vec3(.119,.079,.051);
	vec3 slope = cos(phase) * amp;
	grad = vec2(dot(slope,vec3(.29,-.37,.63)), dot(slope,vec3(.67,.31,-.26)));
	VERTEX = vec3(p.x, dot(amp,sin(phase)), p.y - 289.8);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	vec3 toward = normalize(CAMERA_POSITION_WORLD - at);
	float range = length(CAMERA_POSITION_WORLD - at);
	vec2 uv = p * vec2(.026,.059);
	vec2 wind = vec2(.0045,.013) * tide_time;
	float chop = texture(swell, uv + wind).r;
	float ripple = texture(swell, uv.yx * vec2(1.94,1.28) - wind.yx).r;
	float wash = texture(swell, p * .006 - wind * .12).r;
	vec2 tilt = grad + (vec2(chop, ripple) - .5) * (.37 - smoothstep(54.,162.,range) * .24);
	vec3 n = normalize(vec3(-tilt.x, 1., -tilt.y));
	vec3 bounce = reflect(-toward, n);
	vec3 sun = normalize(vec3(.41, .682, .606));
	float lit = max(0.,dot(bounce,sun));
	float height = at.y - sea_level;
	float shore = p.y - 40.;
	float shallows = 1. - smoothstep(2., 36., shore + (wash - .5) * 18.);
	// Cut the swells into broad pools of blue, teal and jade. The crests and
	// the moving reflections below share the same tide, normals and wind.
	float surface = .52 * chop + .08 * ripple + .4 * wash + .96 * height + tilt.y * .72;
	float detail = 1. - smoothstep(31.,81.,range);
	vec3 blue = mix(vec3(.007,.031,.22), vec3(.0,.126,.34), shallows);
	vec3 teal = mix(vec3(.004,.147,.44), vec3(.0,.409,.55), shallows);
	vec3 jade = mix(vec3(.0,.385,.69), vec3(.05,.83,.65), shallows);
	vec3 paint = mix(blue, teal, smoothstep(.343,.398,surface));
	paint = mix(paint, jade, smoothstep(.612,.669,surface));
	vec3 water = mix(teal, paint, detail);
	float sky = pow(1. - max(.0, dot(toward, n)), 3.);
	vec3 reflection = mix(vec3(.79,.86,.87), vec3(.17,.51,.82), smoothstep(.0,.61,bounce.y));
	water = mix(water, reflection, sky * .255);
	water += vec3(1.,.85,.54) * (.42 * pow(lit,16.) + 1.45 * pow(lit,175.));
	// Fast broken glints stretch across the wind and ride on a dark lip.
	float glint = abs(ripple - chop) + tilt.y * .48;
	float sparkle = smoothstep(.396,.446,glint);
	float lip = smoothstep(.355,.396,glint) - sparkle;
	water *= 1. - .38 * detail * lip;
	water += sparkle * vec3(.77,.98,1.) * (.28 + .6 * lit) * detail;

	// Soft silhouettes broken up by the glancing surface normal. Intersect
	// the reflection with each sail plane in the boat's own coordinates.
	for (int i = 0; i < 6; ++i) {
		vec4 hull = fleet[i];
		vec2 bow = vec2(cos(hull.z), -sin(hull.z));
		vec2 lateral = vec2(-bow.y, bow.x);
		vec2 rel = (p - hull.xy) / hull.w;
		vec2 deck = vec2(dot(bow, rel), dot(lateral, rel));
		float footprint = length(deck / vec2(7.8, 1.94));
		water *= .43 + .26 * smoothstep(.65, .86, footprint + chop * .18)
			+ .31 * smoothstep(.86, 1.62, footprint + chop * .18);
		float side = dot(lateral, bounce.xz);
		float t = -deck.y / (abs(side) < .0001 ? .0001 : side);
		if (!has_planar_view && t > 0. && t < 58. && bounce.y > .0) {
			float x = deck.x + t * dot(bow, bounce.xz);
			float y = t * bounce.y + height;
			float blur = .23 + .037 * t;
			float h = 1. - smoothstep(1.72 - blur, 1.72 + blur, y);
			float hull_mask = (1. - smoothstep(6.5 - blur, 7.6 + blur, abs(x))) * h;
			float rise = clamp((y - 3.6) * .088, .0, 1.);
			float span = 6. * (1. - rise);
			float sail = smoothstep(3., 4. + blur, y) * (1. - smoothstep(14., 15., y));
			sail *= 1. - smoothstep(span - blur, span + blur, abs(x - mix(-1.3, 2.8, rise)));
			float falloff = (1. - smoothstep(3., 58., t)) * .52;
			water = mix(water, vec3(.025,.055,.085), hull_mask * falloff);
			water = mix(water, vec3(.94,.84,.68), sail * falloff * .47);
		}
	}
	// The mirrored fleet follows the same tide and motion as the visible boats.
	if (has_planar_view) {
		vec2 flow = tilt * vec2(.067,.113) * (1. - smoothstep(42.,162.,range));
		vec3 reflected = reflected_scene(SCREEN_UV + flow,.74);
		vec3 tint = night ? vec3(3.4,2.7,1.8) : vec3(.66,.81,.91);
		water = mix(water, reflected * tint,.14+.34*sky);
	}
	if (shore < 31.) {
		float focus = caustic_light(p * .65 + tilt * .73,tide_time*.81);
		water += vec3(.22,.58,.54) * smoothstep(.31,.72,focus) * shallows * (1. - sky) * .72;
	}
	// Foam collects at stonework, on broken crests and in the wake.
	vec4 vessel = fleet[5];
	float edge = shore + .49 * sin(tide_time * 1.14 + p.x * .26) + .7 * (ripple - .5);
	float foam = (1. - smoothstep(.1, 2.9, edge)) * smoothstep(.26,.67,chop);
	foam += smoothstep(.803,.93,chop + height * .28) * smoothstep(.42,.73,ripple);
	vec2 dir = vec2(cos(vessel.z), -sin(vessel.z));
	vec2 local = p - vessel.xy;
	float along = -dot(dir,local);
	float side = abs(dot(vec2(-dir.y,dir.x),local));
	float trail = abs(side - (1.55 + along * .23) - .73 * (chop - .5));
	foam += (1. - smoothstep(.16,1.18,trail)) * smoothstep(-5.,1.,along)
		* (1. - smoothstep(5.,29.,along)) * smoothstep(.2,.69,ripple);
	water = mix(water, vec3(.17,.87,.94), .77 * smoothstep(.07,.24,foam));
	water = mix(water, vec3(1.09,1.14,.985), smoothstep(.34,.47,foam));
	if (night) {
		vec3 moon = normalize(vec3(.29,.332,1.));
		float shine = max(0., dot(bounce, moon));
		float tremor = (chop - .5) * 3.2 + tilt.x * 4.6;
		// Lanterns at the end of each quay, broken up by the wind.
		float lamps = exp(-.48 * abs(abs(p.x + tremor) - 19.));
		lamps += .84 * exp(-.37 * abs(p.x - tremor * 1.7));
		lamps *= smoothstep(.45,.78,ripple) * (1. - smoothstep(1.,28.,shore));
		water *= vec3(.079, .116, .282);
		water += vec3(.009,.009,.032) + vec3(1.19,.25,.049) * (.42 * lamps + .58 * smoothstep(.3,.56,lamps));
		water += vec3(.44,.86,1.) * (.16 * pow(shine, 34.) + .21 * smoothstep(.966,.979,shine)
			+ .67 * smoothstep(.992,.996,shine) + .73 * pow(shine,385.));
		ALBEDO = mix(water, vec3(.119,.115,.242), smoothstep(74.,265.,range));
	} else {
		ALBEDO = mix(water, vec3(.89,.793,.657), smoothstep(68.,285.,range));
	}
}
