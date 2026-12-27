// A gold coin with beads, struck runes and a milled edge. The one that decides who begins has a duelist's picture on each
// side; the one of a card's effect (`struck`) a star on its top and a crescent on its bottom, raised in the metal.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/circle.gdshaderinc"

uniform sampler2D near : source_color, filter_linear_mipmap_anisotropic, hint_default_transparent; // the player's side, which lies on top
uniform sampler2D far : source_color, filter_linear_mipmap_anisotropic, hint_default_transparent;
uniform vec4 near_window = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 far_window = vec4(0.0, 0.0, 1.0, 1.0);
uniform float radius = 1.0;
uniform float flash = 0.0;
uniform float struck = 0.0;

const vec3 BLUE = vec3(0.12, 0.5, 1.0);
const vec3 RED = vec3(1.0, 0.16, 0.2);
const float FACE = 0.8; // of the picture's rim, as a share of the coin
const float RIDGES = 90.0;
const float BEADS = 72.0;
const float BEADS_AT = 0.835;
const float RUNES = 26.0;
const vec2 RUNES_AT = vec2(0.905, 0.03); // the middle of their band and half its width
const float LIP = 0.955; // the raised edge begins here
const float STEP = 0.004; // between the places whose heights make a slope
const float STRUCK = 0.012;

varying vec3 spot; // on the coin, 1 at its edge
varying vec3 way;

void vertex() {
	spot = VERTEX / radius;
	way = NORMAL;
}

// Gold as it looks when it faces a bright sky and a dark ground.
vec3 gold(vec3 normal) {
	float light = 0.5 + 0.5 * dot(normal, normalize(vec3(-0.35, 0.8, 0.45)));
	vec3 color = mix(vec3(0.16, 0.06, 0.015), vec3(0.72, 0.42, 0.11), smoothstep(0.2, 0.9, light));
	return color + vec3(1.0, 0.92, 0.7) * pow(light, 14.0) * 0.9;
}

// How high the star or the crescent of a struck coin stands.
float emblem(vec2 at, bool top) {
	float away = length(at);
	if (top) {
		float turn = mod(atan(at.x, -at.y) + PI / 5.0, TAU / 5.0) - PI / 5.0;
		vec2 arm = vec2(abs(sin(turn)), cos(turn)) * away;
		float edge_of_arm = dot(arm - vec2(0.0, 0.6), normalize(vec2(1.0, 0.36)));
		return (smoothstep(0.012, 0.0, edge_of_arm) + clamp(-edge_of_arm / 0.18, 0.0, 1.0) * 2.6) + smoothstep(0.02, 0.0, abs(away - 0.69)) * 0.8;
	}
	float moon = max(away - 0.55, 0.45 - length(at - vec2(0.23, 0.1)));
	return (smoothstep(0.012, 0.0, moon) + clamp(-moon / 0.14, 0.0, 1.0) * 2.0) + smoothstep(0.02, 0.0, abs(away - 0.69)) * 0.8;
}

// How high the struck metal of the rim stands at a place of a side.
float relief(vec2 at) {
	float away = length(at);
	float turn = atan(at.y, at.x) / TAU;
	float along = (fract(turn * BEADS) - 0.5) * TAU * BEADS_AT / BEADS;
	float bead = sqrt(max(1.0 - dot(vec2(along, away - BEADS_AT), vec2(along, away - BEADS_AT)) / 0.0011, 0.0));
	float cell = turn * RUNES;
	float chance = fract(sin(mod(floor(cell), RUNES) * 12.99 + 4.1) * 43758.5);
	float rune = seal_rune(vec2((fract(cell) - 0.5) * 4.4, (RUNES_AT.x - away) / RUNES_AT.y), chance);
	rune *= step(abs(away - RUNES_AT.x), RUNES_AT.y * 1.25);
	float lip = smoothstep(LIP - 0.012, LIP + 0.006, away) * smoothstep(1.02, 0.985, away) * 1.4;
	return max(max(bead, rune * 0.8), lip);
}

float height(vec2 at, bool top) {
	return relief(at) + (struck > 0.0 ? emblem(at, top) : 0.0);
}

void fragment() {
	float away = length(spot.xz);
	bool top = way.y > 0.0;
	if (abs(way.y) < 0.5) {
		float turn = atan(spot.z, spot.x) / TAU * RIDGES;
		ALBEDO = gold(normalize(NORMAL)) * (0.55 + 0.45 * abs(sin(turn * PI)));
	} else {
		vec2 at = vec2(spot.x, top ? spot.z : -spot.z);
		vec4 window = top ? near_window : far_window;
		vec2 inside = window.xy + (at / FACE * 0.5 + 0.5) * window.zw;
		vec4 art = top ? texture(near, inside) : texture(far, inside);
		vec3 tint = top ? BLUE : RED;
		vec3 flat_way = normalize(NORMAL);
		// What is struck into the rim catches the light on one side; a little of the whole coin's curve is in it too.
		float high = height(at, top);
		vec2 slope = vec2(height(at + vec2(STEP, 0.0), top) - high, height(at + vec2(0.0, STEP), top) - high) * STRUCK / STEP;
		vec2 bent = at * 0.45 - slope;
		vec3 rim = gold(normalize(flat_way + vec3(bent.x, -bent.y, 0.0))) * mix(0.62, 1.12, clamp(high, 0.0, 1.0));
		float sheen = exp(-pow((at.x + at.y - (flat_way.y + flat_way.x) * 3.0) * 2.2, 2.0));
		vec3 stage = tint * (0.55 - 0.4 * away);
		vec3 face = mix(stage, art.rgb, art.a);
		face = mix(face, face * vec3(1.15, 1.0, 0.75), 0.4) * (0.7 + 0.4 * max(flat_way.z, 0.0)) + sheen * 0.22;
		float groove = smoothstep(0.03, 0.0, abs(away - FACE));
		vec3 color = mix(face, rim * mix(1.0, 0.55 + 0.45 * clamp(high, 0.0, 1.0), struck) + sheen * 0.07 * struck, max(smoothstep(FACE - 0.01, FACE + 0.01, away), struck));
		ALBEDO = mix(color, struck > 0.0 ? rim * 0.35 : tint * 1.6, groove);
	}
	ALBEDO = mix(ALBEDO, vec3(1.6), flash);
}
