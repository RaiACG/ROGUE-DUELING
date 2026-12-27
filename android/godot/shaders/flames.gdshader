// Flames that leap up in a circle (age 0 to 1), drawn like an anime's: tongues in clear steps of colour, from a white-hot foot
// over the tint to a dark edge, licking upward until they tear off and go out. A cylinder of height 1 is bent into it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/noise.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0, 0.32, 0.08, 1.0);
uniform vec4 heart : source_color = vec4(1.0, 0.93, 0.55, 1.0);
uniform vec4 rim : source_color = vec4(0.0); // a bright edge, for flames with a dark heart
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float foot = 1.0; // its radius at the table
uniform float height = 2.6;

const float SIDE = 0.5; // the share of a cylinder's picture that is its side
const float TONGUES = 5.5;
const float RISE = 3.2; // how fast they lick up
const float FLARE = 0.45; // how far they lean out
const float BURNT_OUT = 0.45; // the age at which they begin to go out

varying float up;

void vertex() {
	up = 1.0 - UV.y / SIDE;
	float grown = 1.0 - pow(1.0 - min(age * 3.0, 1.0), 3.0);
	float turn = UV.x * TAU;
	float gust = noise3(vec3(cos(turn) * 2.0, sin(turn) * 2.0, seed + age * 2.5));
	VERTEX.xz = normalize(VERTEX.xz) * foot * (mix(0.6, 1.0, grown) + up * up * FLARE + (gust - 0.5) * up * 0.5);
	VERTEX.y = up * height * grown * mix(0.6, 1.25, gust);
}

void fragment() {
	float turn = UV.x * TAU;
	vec2 way = vec2(cos(turn), sin(turn));
	float high = up * height;
	// Two layers that rise at different speeds; the finer one frays the tongues' edges.
	float broad = noise3(vec3(way * TONGUES * 0.62, high * 0.75 - age * RISE + seed));
	float fine = noise3(vec3(way * TONGUES * 1.7, high * 1.7 - age * RISE * 2.2 + seed));
	float heat = broad * 0.68 + fine * 0.32;
	float spent = smoothstep(BURNT_OUT, 1.0, age);
	// What is left of the heat after the way up.
	float left = heat - up * 0.74 - spent * 0.75 + 0.04;
	float soft = max(fwidth(left), 0.004);
	vec3 edge = mix(tint.rgb * tint.rgb * 0.35, rim.rgb * 1.2, rim.a);
	vec3 color = mix(edge, tint.rgb * 0.9, smoothstep(0.05 - soft, 0.05 + soft, left));
	color = mix(color, mix(tint.rgb, heart.rgb, 0.6), smoothstep(0.2 - soft, 0.2 + soft, left));
	color = mix(color, heart.rgb * 1.1, smoothstep(0.42 - soft, 0.42 + soft, left));
	ALBEDO = color;
	ALPHA = smoothstep(0.0, soft * 2.0, left) * mix(0.75, 1.0, smoothstep(0.05, 0.17, left)) * smoothstep(0.0, 0.1, up) * tint.a;
}
