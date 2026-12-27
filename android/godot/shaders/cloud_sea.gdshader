// The sea of clouds far below the Celestial Sanctum: moonlit heaps that drift over a deeper, darker layer. All of it
// fades to haze towards the horizon.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D billows : filter_linear_mipmap_anisotropic, repeat_enable; // thickness, moonlight, puffs (ground_art.py)
uniform vec3 haze : source_color = vec3(0.17, 0.14, 0.38);
uniform float shade = 0.23; // the board shall stay the brightest thing in sight

const vec2 HAZE = vec2(60.0, 205.0); // from where to where the distance swallows the clouds
const float SPAN = 64.0; // world units that the picture repeats after
const vec2 DRIFT = vec2(0.0011, 0.0004);
const float RISE = 0.05; // how far the tops stand above the feet, as a share of the picture
const int STEPS = 4; // towards the place where the eye meets a top
const float EDGE = 0.13; // how gradually a cloud begins
// Moonlit blue against the board's warm gold; only the brightest tops blush.
const vec3 LIT = vec3(0.62, 0.68, 1.5);
const vec3 BLUSH = vec3(0.4, 0.08, 0.14);
const vec3 BODY = vec3(0.08, 0.075, 0.36);
const vec3 NIGHT = vec3(0.012, 0.014, 0.085);
// The deeper layer: how much smaller it looks, how it slides and how dark it is.
const float DEEPER = 1.7;
const float DEEPER_SLIDE = 0.12;
const float DEEPER_LIGHT = 0.3;

varying vec2 at;

vec3 cloud(vec3 seen) {
	float light = seen.g * clamp(0.3 + seen.b * 1.3, 0.0, 1.3);
	return BODY * (0.35 + seen.b) + LIT * light * light + BLUSH * light * light * light * seen.r;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 slide = eye.xz / max(eye.y, 0.45);
	vec2 spot = at / SPAN + DRIFT * TIME;
	vec2 top = spot;
	for (int i = 0; i < STEPS; i++) {
		top = mix(top, spot + slide * RISE * texture(billows, top).r, 0.6);
	}
	vec3 seen = texture(billows, top).rgb;
	vec3 below = texture(billows, (spot - slide * DEEPER_SLIDE) * DEEPER + 0.37 - DRIFT * TIME * 0.8).rgb;
	vec3 color = NIGHT + cloud(below) * DEEPER_LIGHT * smoothstep(0.0, 0.3, below.r);
	// The heaps throw their shade on what lies deeper.
	color *= 1.0 - 0.6 * smoothstep(0.0, 0.25, textureLod(billows, top, 4.0).r);
	color = mix(color, cloud(seen), smoothstep(0.0, EDGE, seen.r));
	ALBEDO = mix(color * shade, haze, smoothstep(HAZE.x, HAZE.y, length(at)));
}
