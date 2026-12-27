// The sea far below the Aurora Glacier: snowy floes on black water, which mirrors the northern lights. Below the rims of
// the floes their ice shines turquoise.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D plates : filter_linear_mipmap_anisotropic, repeat_enable; // inside, height, chance (ground_art.py)
uniform sampler2D mist : filter_linear_mipmap, repeat_enable; // clouds, veils
uniform vec3 haze; // in linear light, as the sky has it

const float SPAN = 34.0; // world units that the picture repeats after
const vec2 FLOW = vec2(0.0006, 0.0011);
const float STANDS = 0.005; // how high the snow lies above the water, as a share of the picture
const vec3 WATER = vec3(0.002, 0.012, 0.024);
const vec3 DEEP_ICE = vec3(0.006, 0.12, 0.15);
const vec3 SHADE = vec3(0.022, 0.06, 0.1);
const vec3 SNOW = vec3(0.15, 0.25, 0.32);
const vec3 GREEN = vec3(0.05, 0.62, 0.34);
const vec3 VIOLET = vec3(0.24, 0.1, 0.5);
const vec2 HAZE = vec2(60.0, 205.0);
const float MELTED = 0.42; // more leaves more open water between the floes
const vec2 TO_LIGHT = vec2(-0.0024, -0.003);

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 spot = at / SPAN + FLOW * TIME;
	vec2 slide = eye.xz / max(eye.y, 0.45) * STANDS;
	vec3 floe = texture(plates, spot).rgb;
	float inside = floe.r - MELTED;
	float below = texture(plates, spot - slide).r - MELTED;
	float beside = smoothstep(-0.3, 0.2, textureLod(plates, spot - slide * 1.6, 3.0).r - MELTED);
	// The northern lights in the water: long streaks that waver.
	vec2 wave = (texture(mist, at * vec2(0.09, 0.03) + TIME * vec2(0.007, 0.004)).rg - 0.5) * 0.5;
	float streaks = texture(mist, at * vec2(0.022, 0.006) + wave * 0.12 + TIME * 0.0012).r;
	float curtain = pow(1.0 - clamp(abs(streaks - 0.52) * 5.0, 0.0, 1.0), 2.0);
	vec3 water = WATER + mix(GREEN, VIOLET, smoothstep(0.45, 0.75, texture(mist, at * 0.006).r)) * curtain * 0.2;
	water += DEEP_ICE * beside * beside * 0.22;
	float slope = textureLod(plates, spot, 3.5).g - textureLod(plates, spot + TO_LIGHT * 3.0, 3.5).g;
	float lit = clamp(0.66 + slope * 2.0, 0.0, 1.0);
	vec3 snow = mix(SHADE, SNOW, lit * (0.45 + 0.55 * floe.b));
	snow = mix(DEEP_ICE * 1.4, snow, smoothstep(0.0, 0.07, inside));
	// The wall of ice between the water and the snow's edge.
	float wall = smoothstep(0.0, 0.03, below) * (1.0 - smoothstep(0.0, 0.03, inside));
	vec3 color = mix(water, snow, smoothstep(0.0, 0.03, inside));
	color = mix(color, DEEP_ICE * 0.45, wall);
	// Snow that the wind carries over the ice.
	float drift = smoothstep(0.4, 0.8, textureLod(mist, at * 0.013 + TIME * vec2(0.004, 0.0015), 1.0).r);
	color = mix(color, haze, 0.1 + 0.45 * drift);
	ALBEDO = mix(color, haze, smoothstep(HAZE.x, HAZE.y, length(at)));
}
