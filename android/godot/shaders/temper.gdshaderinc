// The colour of light by its heat, as an anime paints it: a deep, rich shade at its rim, its own colour in its body, and
// only in its very heart nearly white. Brighter light so keeps its colour, where a mere factor would bleach it.
const float TEMPER_DEPTH = 2.4; // how much richer than the colour itself its shade is
const float TEMPER_HEART = 0.72; // how white the heart

// `heat` from 0 to 1.
vec3 temper(vec3 color, float heat) {
	vec3 shade = pow(color, vec3(TEMPER_DEPTH)) * 0.6 + color * 0.04;
	vec3 body = pow(color, vec3(1.35));
	vec3 warm = mix(shade, body, smoothstep(0.0, 0.55, heat));
	return mix(warm, mix(color, vec3(1.0), TEMPER_HEART), smoothstep(0.7, 1.0, heat));
}
