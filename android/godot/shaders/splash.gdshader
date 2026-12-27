// Water that is struck: a crown of jets shoots up in a circle, opens like a flower and falls back in rags (age 0 to 1), drawn
// like an anime's: clear blue with a net of light in it and white foam along its rim. A cylinder of height 1 is bent into it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/noise.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.2, 0.55, 1.0, 1.0);
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float foot = 0.8; // its radius at the table
uniform float height = 2.8;

const float SIDE = 0.5; // the share of a cylinder's picture that is its side
const float JETS = 11.0;
const float SHEET = 0.3; // the height of the water between the jets
const float RISEN = 0.38; // the age at which it is highest
const float OPENS = 1.15; // how far the jets lean out
const float CREST = 0.11; // how wide its foam is
const vec3 FOAM = vec3(0.82, 0.95, 1.0);

varying float up;
varying float tall; // of the crown at this place, 0 to 1

float chance(float n) {
	return fract(sin(mod(n, JETS) * 78.233 + seed) * 43758.5453);
}

// The crown's outline: the taller of the two jets nearest to this place.
float crown(float around) {
	float best = 0.0;
	for (int i = 0; i < 2; i++) {
		float jet = floor(around - 0.5) + float(i);
		float away = around - jet - 0.5 + (chance(jet + 0.3) - 0.5) * 0.35;
		best = max(best, mix(0.45, 1.0, chance(jet)) * smoothstep(0.52, 0.04, abs(away)));
	}
	return SHEET + (1.0 - SHEET) * best;
}

void vertex() {
	up = 1.0 - UV.y / SIDE;
	tall = crown(UV.x * JETS);
	float fall = max(age - RISEN, 0.0) / (1.0 - RISEN);
	float risen = age < RISEN ? 1.0 - pow(1.0 - age / RISEN, 3.0) : 1.0 - fall * fall;
	float open = 1.0 - pow(1.0 - age, 2.0);
	float lean = pow(up, 1.7) * tall * OPENS * open;
	VERTEX.xz = normalize(VERTEX.xz) * foot * (0.7 + 0.5 * open + lean);
	VERTEX.y = up * tall * height * risen;
}

// The net of light in water: bright where two drifting layers of folds meet.
float net(vec2 p) {
	float a = abs(noise3(vec3(p, 1.0 + age * 2.0)) - 0.5);
	float b = abs(noise3(vec3(p * 1.7 + 9.0, 5.0 - age * 2.0)) - 0.5);
	return smoothstep(0.09, 0.0, min(a, b));
}

void fragment() {
	float around = UV.x * TAU;
	float high = up * tall;
	vec2 flow = vec2(UV.x * 26.0, high * 3.4 - age * 5.0);
	float folds = noise3(vec3(flow * vec2(0.8, 0.5), seed));
	// Foam where the water ends, and in flecks that it carries along.
	float below = (1.0 - up) * tall * height;
	float rim = smoothstep(CREST * (0.6 + folds), CREST * 0.4 * (0.6 + folds), below);
	float flecks = smoothstep(0.8, 0.86, noise3(vec3(flow * vec2(1.5, 1.1), seed + 3.0)) + up * 0.08);
	float foam = clamp(rim + flecks, 0.0, 1.0);
	vec3 deep = tint.rgb * tint.rgb * 0.3;
	vec3 color = mix(deep, tint.rgb * 0.8, smoothstep(0.3, 0.7, folds) * 0.65 + high * 0.3);
	color = mix(color, mix(tint.rgb, FOAM, 0.45), net(flow * vec2(0.55, 0.8)) * 0.6);
	color = mix(color, FOAM, foam);
	// It tears as it falls: holes open from the top down.
	float torn = smoothstep(RISEN, 1.0, age);
	float whole = smoothstep(torn * 1.25 - 0.12, torn * 1.25, clouds(vec3(cos(around) * 3.5, high * 4.0 + age * 3.0, sin(around) * 3.5)) + (1.0 - up) * 0.35);
	color = mix(FOAM, color, smoothstep(0.0, 0.12, whole - (1.0 - whole) * torn));
	ALBEDO = color;
	ALPHA = mix(0.72, 0.95, foam) * whole * smoothstep(1.0, 0.86, age) * tint.a;
}
