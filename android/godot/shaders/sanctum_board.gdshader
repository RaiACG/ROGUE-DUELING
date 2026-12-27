// The Celestial Sanctum's drawn surfaces: dark enamel with inlaid gold and engraved light. The lines of light breathe and
// take the colour of the player whose turn it is; on the board each half cracks as its player loses Life Points.
shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/wave.gdshaderinc"
#include "res://shaders/noise.gdshaderinc"
#include "res://shaders/gilt.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D parts : filter_linear_mipmap_anisotropic; // gold, light, sunken floor
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks : hint_default_black, filter_linear_mipmap_anisotropic; // cracks, how late they show
uniform sampler2D mist : filter_linear_mipmap_anisotropic, repeat_enable; // clouds, veils, brushed metal
uniform sampler2D baked : hint_default_white, filter_linear_mipmap_anisotropic; // how light falls on it, half as bright (board_light.py)
uniform vec3 near_color : source_color;
uniform vec3 far_color : source_color;
uniform vec2 active = vec2(0.0); // of the near and the far half
uniform vec2 damage = vec2(0.0);
uniform float heat = 0.12;
uniform float flare = 0.0;
uniform float glow = 0.5; // of the engraved lines
uniform float two_sided = 0.0; // 1 on the board: each half has its player's colour, and they meet in the middle
uniform bool cut_out = false; // the picture is see-through in places
// Enamel of another colour: how much of its own is gone, and what it is dyed with.
uniform float dyed = 0.0;
uniform vec3 dye : source_color = vec3(1.0);

const vec3 SIDE = vec3(0.035, 0.025, 0.12); // the plain enamel of a plate's sides
const vec3 SHEEN = vec3(0.4, 0.26, 0.9);
const vec3 MOONLIGHT = vec3(0.42, 0.5, 1.0);

// The enamel is deep: clouds and stars drift this far below its surface.
const float BELOW = 0.55;
const vec3 ABYSS = vec3(0.004, 0.005, 0.03);
const vec3 NEBULA = vec3(0.035, 0.016, 0.17);
const vec3 NEBULA_LIGHT = vec3(0.05, 0.16, 0.42);
// The zones are wells of this depth, whose walls are seen from the side; the picture shows this much of the table.
const float WELL = 0.2;
const vec2 PICTURE = vec2(14.4, 11.0);
const vec3 WALL = vec3(0.055, 0.045, 0.17);
// How much of its player's colour a half takes on, most of it where they meet; and the stream of light where they meet.
const float SIDE_TINT = 0.15;
const float SIDE_FAR = 5.0;
const float MEETING = 1.3; // how gradually one colour turns into the other
const float FRONT_WIDTH = 0.34;
const float FRONT_LIGHT = 0.5;
const float BAKED_DEPTH = 2.8; // how strongly the baked shadows and lights show
const vec3 SATIN = vec3(0.004, 0.006, 0.02); // what the enamel throws back of the baked light, and of its player's colour
const float SATIN_SIDE = 0.016;
const float GOLD_BAKED = 0.6;
const vec3 LIP = vec3(0.05, 0.07, 0.24);
// The rim of a zone throws its shadow onto the sunken floor, away from the sun.
const vec2 TO_SUN = vec2(0.0036, 0.0062);

varying vec2 spot; // on the table

vec3 in_dye(vec3 enamel) {
	return mix(enamel, dot(enamel, vec3(0.3, 0.35, 0.35)) * dye * 2.0, dyed);
}

// What is seen inside the enamel at a place, from below its surface.
vec3 inside(vec2 at, vec3 eye) {
	vec2 sunk = at - eye.xz / max(eye.y, 0.25) * BELOW;
	float slow = TIME * 0.02;
	float cloud = texture(mist, sunk * 0.085 + vec2(slow, slow * 0.6) * 0.12).r;
	float veil = texture(mist, sunk * 0.11 - vec2(slow * 0.7, slow) * 0.16).g;
	vec3 color = mix(ABYSS, NEBULA, smoothstep(0.35, 0.95, cloud) * 0.75);
	color += NEBULA_LIGHT * veil * veil * cloud * 0.4;
	vec2 cell = floor(sunk * 6.0);
	float seed = hash3(vec3(cell, 3.0));
	vec2 star = fract(sunk * 6.0) - vec2(0.2) - 0.6 * vec2(hash3(vec3(cell, 7.0)), hash3(vec3(cell, 9.0)));
	float twinkle = 0.55 + 0.45 * sin(TIME * (0.7 + seed) + seed * 40.0);
	color += vec3(0.75, 0.82, 1.0) * smoothstep(0.045, 0.0, length(star)) * step(0.8, seed) * twinkle;
	return color;
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec4 drawn = texture(picture, UV);
	vec3 part = texture(parts, UV).rgb * COLOR.r;
	vec2 crack = texture(cracks, UV).rg * COLOR.r;
	float gold = part.r;
	drawn.rgb = mix(in_dye(mix(SIDE, drawn.rgb, COLOR.r)), drawn.rgb, gold);
	float far_half = smoothstep(0.02, -0.02, spot.y);
	float hurt = mix(damage.x, damage.y, far_half);
	// Cracks open first where they come early, and grow wider.
	float open = smoothstep(crack.g * 0.8 - 0.05, crack.g * 0.8 + 0.12, hurt * 0.95) * step(0.001, hurt);
	float split = smoothstep(0.08, 0.35, crack.r) * open;
	if (cut_out) {
		ALPHA = drawn.a;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	}
	float pool = pool_at(spot);
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float flat_there = COLOR.r * (cut_out ? 0.0 : 1.0);
	// The drawn enamel lies like a glaze over what is inside it.
	vec3 glaze = drawn.rgb;
	float lip = 0.0;
	float glow_there = part.g;
	vec3 fallen = vec3(1.0);
	if (flat_there > 0.0) {
		float sunken = part.b;
		float under_rim = sunken * (1.0 - textureLod(parts, UV + TO_SUN, 3.0).b);
		vec2 lower = UV - eye.xz / max(eye.y, 0.25) * WELL / PICTURE;
		float floor_there = textureLod(parts, lower, 0.0).b;
		float wall = sunken * (1.0 - floor_there);
		// The star chart is engraved in the floor, not in the air above it.
		vec3 below = mix(glaze, in_dye(texture(picture, lower).rgb), sunken * floor_there);
		glow_there = mix(part.g, texture(parts, lower).g * floor_there, sunken);
		vec3 enamel = below * mix(0.26, 0.42, sunken) + in_dye(inside(spot, eye)) * mix(0.34, 0.08, sunken);
		vec3 owner = mix(near_color, far_color, smoothstep(MEETING, -MEETING, spot.y));
		enamel += owner * SIDE_TINT * two_sided * mix(1.0, 0.3, smoothstep(0.0, SIDE_FAR, abs(spot.y))) * mix(0.75, 0.16, sunken);
		glaze = mix(glaze, enamel, (1.0 - gold) * flat_there);
		fallen = mix(fallen, pow(texture(baked, mix(UV, lower, sunken * floor_there)).rgb * 2.0, vec3(BAKED_DEPTH)), two_sided);
		glaze *= mix(vec3(1.0 - 0.85 * under_rim), fallen, two_sided);
		glaze = mix(glaze, in_dye(WALL) * (0.4 + 0.6 * textureLod(parts, lower, 3.0).b), wall);
		// The side of the well that faces the sun catches it.
		lip = sunken * (1.0 - textureLod(parts, UV - TO_SUN * 0.5, 2.0).b);
	}
	// Worn gold: brighter where hands polished it, darker in its hollows.
	float worn = texture(mist, spot * 0.31).r;
	float grain = texture(mist, spot * 0.9).b;
	ALBEDO = glaze * pool * mix(1.0, 0.04, split) * (1.0 - gold);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(relief, UV).rgb, COLOR.r);
	NORMAL_MAP_DEPTH = 1.35;
	// Enamel may not mirror so much of the light that its colour is lost.
	ROUGHNESS = mix(0.42 + worn * 0.2, 0.2 + worn * 0.26, gold);
	// Down in the wells nothing mirrors the sky, or they would look like milk glass.
	SPECULAR = mix(mix(0.07, 0.0, part.b), 0.5, gold);
	// Enamel catches the violet of the sky where it turns away from the eye.
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 side = mix(near_color, far_color, far_half);
	float turn = mix(active.x, active.y, far_half);
	// Light runs through the engraved lines from the middle outwards.
	float run = pow(0.5 + 0.5 * sin(length(spot) * 1.5 - TIME * 1.1), 6.0);
	float breath = 0.6 + 0.9 * run;
	EMISSION = mix(MOONLIGHT, side, turn * 0.75) * glow_there * breath * (glow + turn * 0.3 + flare) * pool;
	vec3 slope = mat3(TANGENT, BINORMAL, NORMAL) * ((texture(relief, UV).rgb * 2.0 - 1.0) * vec3(1.0, 1.0, 0.6));
	EMISSION += gilt(normalize(slope), normalize(VIEW)) * gold * (0.75 + worn * 0.35 + grain * 0.1 + glint_at(spot, TIME)) * mix(vec3(1.0), fallen, GOLD_BAKED) * pool;
	vec3 half_color = mix(near_color, far_color, smoothstep(MEETING, -MEETING, spot.y));
	EMISSION += (in_dye(SATIN) + half_color * SATIN_SIDE) * fallen * two_sided * COLOR.r * (1.0 - gold) * pool;
	EMISSION += in_dye(SHEEN) * edge * (1.0 - gold) * 0.35 * pool;
	EMISSION += in_dye(LIP) * lip * pool;
	EMISSION += wave_color * (gold * 0.5 + glow_there) * wave_there(spot) * 2.6;
	// The two halves meet in a stream of light that flows out from the middle, under the gold and beside the zones.
	float drift_there = texture(mist, vec2(abs(spot.x) * 0.16 - TIME * 0.05, spot.y * 0.45)).g;
	float front = exp(-pow(spot.y / FRONT_WIDTH, 2.0)) * smoothstep(7.0, 2.0, abs(spot.x)) * (1.0 - gold) * (1.0 - part.b);
	EMISSION += half_color * front * drift_there * two_sided * FRONT_LIGHT * flat_there;
	// A crack is black; only deep inside it light is left.
	float heart = smoothstep(0.42, 0.8, crack.r) * open;
	EMISSION += mix(side, vec3(1.0), 0.35) * (1.7 * split * smoothstep(0.2, 1.0, heat) + heart * (0.35 + heat));
	EMISSION *= 1.0 - split * (1.0 - heart) * (1.0 - smoothstep(0.2, 1.0, heat));
}
