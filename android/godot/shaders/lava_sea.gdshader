// The sea of lava far below the Dragon's Forge: black crust in plates that drift, glowing where they part.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D plates : filter_linear_mipmap_anisotropic, repeat_enable; // inside, height, chance (ground_art.py)
uniform sampler2D mist : filter_linear_mipmap, repeat_enable; // clouds, veils
uniform vec3 haze; // in linear light, as the sky has it

const float SPAN = 38.0; // world units that the picture repeats after
const vec2 FLOW = vec2(0.0016, 0.0007);
const float STANDS = 0.022; // how high the crust stands above the glow, as a share of the picture
const vec3 CRUST = vec3(0.021, 0.015, 0.02);
const vec3 EDGE = vec3(0.3, 0.02, 0.004);
const vec3 HOT = vec3(1.0, 0.16, 0.012);
const vec3 HEART = vec3(1.0, 0.55, 0.12);
const float GLOW = 0.62; // the board shall stay the brightest thing in sight
const vec2 HAZE = vec2(60.0, 205.0);
const float SMOKE = 0.42; // darker than the haze in the distance
const vec2 TO_LIGHT = vec2(0.0022, -0.0028);

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	// Heat bends what lies below it a little.
	vec2 shimmer = (texture(mist, at * 0.03 + TIME * 0.012).rg - 0.5) * 0.004;
	vec2 spot = at / SPAN + FLOW * TIME + shimmer;
	vec2 slide = eye.xz / max(eye.y, 0.45) * STANDS;
	vec3 crust = texture(plates, spot).rgb;
	float inside = (crust.r - 0.1) / 0.9;
	// The glow lies deeper than the crust: beside a plate the eye looks under its rim.
	float deep = (textureLod(plates, spot - slide, 2.0).r - 0.1) / 0.9;
	float around = 1.0 - (textureLod(plates, spot, 5.0).r - 0.1) / 0.9;
	float pulse = 0.65 + 0.7 * texture(mist, at * 0.011 - TIME * 0.004).r;
	float open = smoothstep(0.075, 0.02, inside);
	float heat = clamp(1.0 - deep * 7.0, 0.0, 1.0) * pulse;
	float skin = textureLod(mist, at * 0.16 + TIME * 0.006, 2.0).r - 0.5;
	heat = clamp(heat + skin * 0.7, 0.0, 1.3);
	vec3 lava = mix(EDGE, HOT, smoothstep(0.1, 0.75, heat)) + HEART * smoothstep(0.6, 1.3, heat);
	float slope = textureLod(plates, spot, 1.5).g - textureLod(plates, spot + TO_LIGHT, 1.5).g;
	vec3 stone = CRUST * (0.55 + crust.b * 0.5 + slope * 9.0);
	stone += EDGE * pow(around, 3.0) * (0.25 + max(slope, 0.0) * 4.0) * pulse;
	stone += HOT * smoothstep(0.26, 0.05, inside) * 0.16 * pulse;
	vec3 color = mix(max(stone, vec3(0.0)), lava, open) * GLOW;
	// Smoke drifts between the board and the lava.
	float smoke = smoothstep(0.35, 0.75, textureLod(mist, at * 0.013 + TIME * vec2(0.0022, 0.0009), 1.0).r);
	color = mix(color, haze * SMOKE, 0.18 + 0.5 * smoke);
	ALBEDO = mix(color, haze, smoothstep(HAZE.x, HAZE.y, length(at)));
}
