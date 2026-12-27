// A gold coin, modelled in Blender (tools/godot/coin_art.py): beads, runes, a raised lip and a milled edge. The one that
// decides who begins has a duelist's picture on each side; the one of a card's effect (`struck`) a star on its top and a
// crescent on its bottom.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://shaders/studio.gdshaderinc"

uniform sampler2D near : source_color, filter_linear_mipmap_anisotropic, hint_default_transparent; // the player's side, which lies on top
uniform sampler2D far : source_color, filter_linear_mipmap_anisotropic, hint_default_transparent;
uniform sampler2D sides : filter_linear_mipmap_anisotropic; // of the star and of the crescent: which way the metal looks, light
uniform vec4 near_window = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 far_window = vec4(0.0, 0.0, 1.0, 1.0);
uniform float radius = 1.0;
uniform float flash = 0.0;
uniform float struck = 0.0;

const vec3 BLUE = vec3(0.12, 0.5, 1.0);
const vec3 RED = vec3(1.0, 0.16, 0.2);
const float FACE = 0.8; // of the picture's rim, as a share of the coin
const float RIDGES = 90.0;
const float RIDGE = 0.8; // how steep they are
const float DEPTH_OF_RELIEF = 1.7;
const float BULGE = 0.32; // a side is a little round, so that the light runs over it
const vec3 TO_LIGHT = vec3(-0.14, 0.24, 0.0); // a coin at rest leans into the light a little
const float HOLLOW = 0.22; // what the deepest places keep of the light

varying vec3 spot; // on the coin, 1 at its edge
varying vec3 way;

void vertex() {
	spot = VERTEX / radius;
	way = NORMAL;
}

void fragment() {
	float away = length(spot.xz);
	bool top = way.y > 0.0;
	mat3 to_view = mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX;
	if (abs(way.y) < 0.5) {
		float turn = atan(spot.z, spot.x) * RIDGES;
		vec3 along = to_view * vec3(-spot.z, 0.0, spot.x);
		ALBEDO = studio_gold(normalize(normalize(NORMAL) + normalize(along) * sin(turn) * RIDGE)) * (0.6 + 0.4 * cos(turn));
	} else {
		// `at` runs to the right and down as a player sees this side.
		vec2 at = vec2(spot.x, top ? spot.z : -spot.z);
		vec3 right = normalize(to_view * vec3(1.0, 0.0, 0.0));
		vec3 down = normalize(to_view * vec3(0.0, 0.0, top ? 1.0 : -1.0));
		vec3 flat_way = normalize(NORMAL);
		vec2 on_side = clamp(at * 0.5 + 0.5, 0.002, 0.998);
		vec3 modelled = texture(sides, vec2((on_side.x + (top ? 0.0 : 1.0)) * 0.5, on_side.y)).rgb;
		vec2 bent = (modelled.rg * 2.0 - 1.0) * vec2(1.0, -1.0) * DEPTH_OF_RELIEF + at * BULGE;
		vec3 rim = studio_gold(normalize(flat_way + TO_LIGHT + right * bent.x + down * bent.y)) * mix(HOLLOW, 1.0, modelled.b);
		vec4 window = top ? near_window : far_window;
		vec2 inside = window.xy + (at / FACE * 0.5 + 0.5) * window.zw;
		vec4 art = top ? texture(near, inside) : texture(far, inside);
		vec3 tint = top ? BLUE : RED;
		float sheen = exp(-pow((at.x + at.y - (flat_way.y + flat_way.x) * 3.0) * 2.2, 2.0));
		vec3 stage = tint * (0.55 - 0.4 * away);
		vec3 face = mix(stage, art.rgb, art.a);
		face = mix(face, face * vec3(1.15, 1.0, 0.75), 0.4) * (0.7 + 0.4 * max(flat_way.z, 0.0)) + sheen * 0.22;
		vec3 framed = mix(face, rim, smoothstep(FACE - 0.01, FACE + 0.01, away));
		framed = mix(framed, tint * 1.6, smoothstep(0.03, 0.0, abs(away - FACE)));
		ALBEDO = mix(framed, rim, struck);
	}
	ALBEDO = mix(ALBEDO, vec3(1.6), flash);
}
