// The sea of clouds far below the Celestial Sanctum. It has height: the eye goes down through it in steps, so that near
// tops slide over what lies deeper. The moon lights the tops, the gaps sink into the night, and all of it fades to haze.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D mist : filter_linear_mipmap, repeat_enable; // clouds, veils
uniform vec3 haze : source_color = vec3(0.17, 0.14, 0.38);
uniform float shade = 0.27; // the board shall stay the brightest thing in sight

const int STEPS = 14;
// The flattest look for which the steps still lie close together; below it they would show as rungs, one behind the other.
const float FLATTEST = 0.62;
const float SOFT = 0.34; // how gradually a cloud begins
const float HIDDEN = 0.03; // nothing below is seen any more
const vec2 HAZE = vec2(50.0, 205.0); // from where to where the distance swallows the clouds
const float BLUR = 1.2; // finer shapes than this would show the steps
const float THICK = 13.0; // world units from the highest tops to the ground of the gaps
const float SPAN = 105.0; // world units that the largest shapes repeat after
const vec2 TO_MOON = vec2(-1.6, -2.2);
// Moonlit blue against the board's warm gold; only the brightest tops blush.
const vec3 LIT = vec3(0.4, 0.5, 1.15);
const vec3 BLUSH = vec3(0.42, 0.06, 0.1);
const vec3 BODY = vec3(0.1, 0.09, 0.46);
const vec3 UNDERSIDE = vec3(0.018, 0.018, 0.13);
const vec3 NIGHT = vec3(0.008, 0.01, 0.06);

varying vec2 at;

// How high the clouds stand at a place, from 0 to 1.
float height(vec2 spot) {
	float drift = TIME * 0.0011;
	float broad = texture(mist, spot / SPAN + drift, BLUR).r;
	float lumps = texture(mist, spot / SPAN * 3.3 - drift * 1.7, BLUR).r;
	float wisps = texture(mist, spot / SPAN * 9.0 + drift * 2.5, BLUR).r;
	return broad * 0.68 + lumps * 0.29 + wisps * 0.03;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 slide = -eye.xz / max(eye.y, FLATTEST) * THICK / float(STEPS);
	vec3 color = vec3(0.0);
	float seen = 1.0;
	// Each pixel begins a little deeper or less deep than its neighbours, so that no step shows as an edge.
	float chance = fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671106, 0.0058372))));
	float begin = mix(0.3, 0.7, chance);
	for (int i = 0; i < STEPS; i++) {
		float level = 1.0 - (float(i) + begin) / float(STEPS);
		vec2 spot = at + slide * (float(i) + begin);
		float stands = height(spot);
		float cover = smoothstep(0.0, SOFT, stands - (0.4 + level * 0.42));
		if (cover <= 0.0) {
			continue;
		}
		float toward = clamp((stands - height(spot + TO_MOON)) * 8.0 + 0.2, 0.0, 1.0);
		vec3 cloud = mix(UNDERSIDE, BODY, level) + (LIT + BLUSH * level * toward) * toward * (0.12 + level * level * 1.05);
		color += seen * cover * cloud;
		seen *= 1.0 - cover;
		if (seen < HIDDEN) {
			break;
		}
	}
	color += seen * NIGHT;
	ALBEDO = mix(color * shade, haze, smoothstep(HAZE.x, HAZE.y, length(at)));
}
