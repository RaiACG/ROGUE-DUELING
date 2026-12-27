// Stars of many sizes, strewn over cells of equal size; `at` in radians along the horizon and up.
const float STARS = 95.0; // cells for each radian

float stars(vec2 at) {
	vec2 cell = floor(at * STARS);
	vec3 mixed = vec3(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9)));
	vec3 chance = fract(sin(mixed) * 43758.5);
	float far = length(fract(at * STARS) - 0.2 - 0.6 * chance.xy);
	float size = chance.z * chance.z * chance.z;
	return smoothstep(0.05 + 0.11 * size, 0.0, far) * step(0.74, chance.z) * (size * 1.7 - 0.55);
}
