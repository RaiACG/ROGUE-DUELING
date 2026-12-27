// The gold of the Celestial Sanctum as a painter sees it: near black in its depths, a warm body, a pale band where it
// mirrors the horizon and one hot edge. It is made from the mirrored view alone, so that it stays metal in any light.
const vec3 GILT_DEPTH = vec3(0.045, 0.02, 0.02);
const vec3 GILT_SHADE = vec3(0.26, 0.115, 0.05);
const vec3 GILT_BODY = vec3(0.78, 0.42, 0.12);
const vec3 GILT_PALE = vec3(1.0, 0.76, 0.42);
const vec3 GILT_HOT = vec3(1.0, 0.93, 0.74);

// Another metal in its place: how much of the gold's own colour is gone, and the tint of what comes instead.
uniform float alloy = 0.0;
uniform vec3 alloy_tint : source_color = vec3(1.0);

vec3 alloyed(vec3 gold) {
	return mix(gold, dot(gold, vec3(0.36, 0.52, 0.12)) * alloy_tint * 1.3, alloy);
}

// `normal` and `view` in view space.
vec3 gilt(vec3 normal, vec3 view) {
	vec3 mirrored = reflect(-view, normal);
	float high = mirrored.y * 0.5 + 0.5 + mirrored.x * 0.12;
	vec3 color = mix(GILT_DEPTH, GILT_SHADE, smoothstep(0.05, 0.4, high));
	color = mix(color, GILT_BODY, smoothstep(0.35, 0.6, high));
	color = mix(color, GILT_PALE, smoothstep(0.62, 0.78, high));
	// Above the horizon it mirrors the night again.
	color = mix(color, GILT_SHADE * 1.5, smoothstep(0.8, 0.86, high));
	color = mix(color, GILT_BODY, smoothstep(0.88, 1.05, high));
	return alloyed(color + GILT_HOT * exp(-pow((high - 0.78) * 26.0, 2.0)) * 0.55);
}

// The light falls on the middle of the board; around it the arena sinks into dusk.
const vec2 POOL_SHAPE = vec2(0.8, 1.0);
const float POOL_FAR = 9.6;
const float POOL_NEAR = 1.2;
const float DUSK = 0.13;

float pool_at(vec2 spot) {
	return mix(DUSK, 1.0, smoothstep(POOL_FAR, POOL_NEAR, length(spot * POOL_SHAPE)));
}

// From time to time a glint runs over all the gold, from one corner to the other.
const float GLINT_EVERY = 9.0;
const float GLINT_SPEED = 9.0;

float glint_at(vec2 spot, float time) {
	float front = mod(time, GLINT_EVERY) * GLINT_SPEED - 14.0;
	return exp(-pow((spot.x + spot.y * 0.6 - front) * 0.9, 2.0)) * 1.3;
}
