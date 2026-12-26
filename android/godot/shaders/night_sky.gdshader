// The night around the Celestial Sanctum: a low moon and stars behind banks of moonlit clouds, which run into the haze of
// the cloud sea at the horizon. The board is lit by the sunset the sky once was (`sky_light`), which is not seen itself.
shader_type sky;

uniform sampler2D clouds : source_color, filter_linear_mipmap, repeat_enable; // halfway around the horizon
uniform sampler2D mist : filter_linear_mipmap, repeat_enable; // its first channel marks the face of the moon
uniform sampler2D sky_light : source_color, filter_linear, repeat_enable;
uniform vec3 haze : source_color = vec3(0.17, 0.14, 0.38); // as the cloud sea has it

const vec3 ZENITH = vec3(0.004, 0.005, 0.03);
const vec3 LOW = vec3(0.05, 0.035, 0.17);
const vec3 BLUSH = vec3(0.16, 0.035, 0.14);
const vec3 MOONLIGHT = vec3(0.62, 0.66, 1.0);
const vec3 MOON_FACE = vec3(1.0, 0.95, 0.88);
const vec2 MOON = vec2(-0.16, 0.222); // to the right of the way the duel's camera looks, and up; in radians
const float MOON_SIZE = 0.062;
const float CLOUD_TOP = 0.3927; // how high the picture of the clouds reaches
const float STARS = 95.0; // cells for each radian
const float CLOUD_LIGHT = 0.8;

// Stars of many sizes, strewn over cells of equal size.
float stars(vec2 at) {
	vec2 cell = floor(at * STARS);
	vec3 chance = fract(sin(vec3(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9)))) * 43758.5);
	float far = length(fract(at * STARS) - 0.2 - 0.6 * chance.xy);
	float size = chance.z * chance.z * chance.z;
	return smoothstep(0.05 + 0.11 * size, 0.0, far) * step(0.74, chance.z) * (size * 1.7 - 0.55);
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = textureLod(sky_light, SKY_COORDS, 0.0).rgb;
	} else {
		float up = asin(clamp(EYEDIR.y, -1.0, 1.0));
		float along = atan(EYEDIR.x, -EYEDIR.z);
		vec3 color = mix(LOW, ZENITH, smoothstep(0.0, 0.9, up)) + BLUSH * exp(-max(up, 0.0) * 9.0);
		color += MOONLIGHT * stars(vec2(along * cos(up), up)) * smoothstep(0.05, 0.3, up);
		vec2 to_moon = (vec2(along, up) - MOON) * vec2(cos(MOON.y), 1.0);
		float far = length(to_moon);
		color += MOONLIGHT * (0.2 * exp(-far * 5.0) + 0.3 * exp(-far * 17.0));
		vec2 face = to_moon / MOON_SIZE;
		float seas = smoothstep(0.3, 0.75, textureLod(mist, face * 0.11 + 0.3, 4.5).r);
		float bulge = sqrt(max(1.0 - dot(face, face), 0.0));
		vec3 moon = MOON_FACE * (0.8 + 0.35 * bulge) * (1.0 - 0.34 * seas);
		color = mix(color, moon, smoothstep(1.0, 0.97, length(face)));
		if (up < CLOUD_TOP) {
			vec4 cloud = textureLod(clouds, vec2(along / PI, 1.0 - max(up, 0.001) / CLOUD_TOP), 0.0);
			vec3 light = cloud.rgb * CLOUD_LIGHT + cloud.rgb * MOONLIGHT * 0.9 * exp(-far * 3.5);
			color = mix(color, light, cloud.a * smoothstep(CLOUD_TOP, CLOUD_TOP * 0.9, up));
		}
		COLOR = mix(haze, color, smoothstep(-0.005, 0.06, up));
	}
}
