// An explosion drawn like in an anime (age 0 to 1): a ball that billows out in flat steps of light, from a bright heart to
// the colour of the attack, its deep shade and smoke, and is eaten away by holes.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

#include "res://shaders/noise.gdshaderinc"
#include "res://shaders/temper.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0, 0.4, 0.1, 1.0);
uniform vec4 heart : source_color = vec4(1.0, 0.95, 0.75, 1.0);
uniform vec4 smoke : source_color = vec4(0.1, 0.06, 0.2, 1.0);
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float lumps = 0.42; // how far it billows

const float HEART_LIGHT = 1.2;
const float HOLLOW = 0.55; // how much of its light reaches between two billows, which keeps the attack's colour: grey dulls gold

varying vec3 ball;
varying float swell;

void vertex() {
	ball = normalize(VERTEX);
	swell = clouds(ball * 2.1 + vec3(seed, seed * 0.7 - age * 1.6, seed));
	VERTEX *= 1.0 + (swell - 0.5) * 2.0 * lumps;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fine = clouds(ball * 5.2 + vec3(seed, -age * 2.6 + seed, 0.0));
	// It cools from its hollows and its rim inwards; what it cools to is still lit by its heart.
	float heat = swell * 0.7 + fine * 0.5 + facing * 0.45 - age * 1.25;
	vec3 shade = temper(tint.rgb, 0.0);
	vec3 color = mix(smoke.rgb, shade, 0.3 + facing * 0.2);
	color = mix(color, shade, smoothstep(0.02, 0.1, heat));
	// Each step of heat leans further from the attack's colour to that of its heart: red, orange, yellow, white.
	color = mix(color, tint.rgb * 0.8, smoothstep(0.17, 0.29, heat));
	color = mix(color, mix(tint.rgb, heart.rgb, 0.28), smoothstep(0.39, 0.51, heat));
	color = mix(color, mix(tint.rgb, heart.rgb, 0.62) * 1.1, smoothstep(0.59, 0.71, heat));
	color = mix(color, heart.rgb * HEART_LIGHT, smoothstep(0.82, 0.9, heat));
	// Its billows stand out from the hollows between them, except where it still glows white.
	float raised = smoothstep(0.28, 0.62, swell * 0.7 + fine * 0.3);
	vec3 hollow = mix(vec3(HOLLOW), tint.rgb * tint.rgb, 0.6);
	color *= mix(mix(hollow, vec3(1.12), raised), vec3(1.0), smoothstep(0.7, 0.95, heat));
	// A fine line of light along its rim lifts it off the table.
	color += tint.rgb * smoothstep(0.45, 0.2, facing) * 0.35;
	ALBEDO = color;
	float eaten = smoothstep(0.25, 1.0, age) * 0.9;
	float whole = smoothstep(eaten - 0.12, eaten + 0.06, fine * 0.75 + swell * 0.3);
	ALPHA = whole * smoothstep(0.0, 0.3 + age * 0.4, facing) * smoothstep(1.0, 0.75, age) * tint.a;
}
