// A die of deep blue lacquer with gold pips and a gold line around each side. Its corners are round.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform float edge = 1.0; // its length
uniform float flash = 0.0;

const float ROUND = 0.17; // of the corners, by the edge
const vec3 LACQUER = vec3(0.006, 0.026, 0.12);
const vec3 SHEEN = vec3(0.2, 0.5, 1.0);
const vec3 GOLD_SHADE = vec3(0.3, 0.14, 0.03);
const vec3 GOLD_SHINE = vec3(1.0, 0.78, 0.32);
const float PIP = 0.092; // its radius
const float APART = 0.25; // of the pips
const float FRAME = 0.385; // where the line runs
const vec3 SUN = vec3(-0.45, 0.75, 0.5);

varying vec3 spot;
varying vec3 way;

void vertex() {
	vec3 at = VERTEX / edge;
	vec3 heart = clamp(at, vec3(ROUND - 0.5), vec3(0.5 - ROUND));
	way = normalize(at - heart);
	VERTEX = (heart + way * ROUND) * edge;
	NORMAL = way;
	spot = VERTEX / edge;
}

// The way from the nearest pip's middle to a place of a side.
vec2 nearer(vec2 one, vec2 other) {
	return dot(one, one) < dot(other, other) ? one : other;
}

vec2 from_pip(vec2 at, int number) {
	vec2 near = vec2(1.0);
	if (number % 2 == 1) {
		near = at;
	}
	if (number > 1) {
		near = nearer(near, nearer(at - vec2(-APART, APART), at - vec2(APART, -APART)));
	}
	if (number > 3) {
		near = nearer(near, nearer(at - vec2(APART), at + vec2(APART)));
	}
	if (number == 6) {
		near = nearer(near, nearer(at - vec2(APART, 0.0), at + vec2(APART, 0.0)));
	}
	return near;
}

void fragment() {
	// The numbers lie as in die_throw.gd.
	vec3 size = abs(spot);
	vec2 at;
	int number;
	if (size.y > size.x && size.y > size.z) {
		at = spot.xz;
		number = spot.y > 0.0 ? 1 : 6;
	} else if (size.z > size.x) {
		at = spot.xy;
		number = spot.z > 0.0 ? 2 : 5;
	} else {
		at = spot.zy;
		number = spot.x > 0.0 ? 3 : 4;
	}
	vec3 normal = normalize(NORMAL);
	vec3 sun = normalize(SUN);
	float light = 0.5 + 0.5 * dot(normal, sun);
	float shine = pow(max(dot(normal, normalize(sun + VIEW)), 0.0), 40.0);
	float rim = pow(1.0 - max(dot(normal, VIEW), 0.0), 2.5);
	vec3 color = LACQUER * (0.2 + 1.9 * light * light) + SHEEN * (rim * 0.45 + shine * 0.9);
	// Measured in space, for a side's own measure jumps at its edges.
	float soft = length(fwidth(spot)) * 0.6;
	vec2 inside = from_pip(at, number) / PIP;
	float pressed = (length(inside) - 1.0) * PIP;
	// A pip is a hollow: the wall below catches the light, the one above lies in the shade.
	float wall = dot(inside, vec2(0.45, -0.9)) * smoothstep(0.3, 1.0, length(inside));
	vec3 metal = mix(GOLD_SHADE, GOLD_SHINE, clamp(0.1 + 0.6 * light + 0.5 * wall, 0.0, 1.0)) + shine * 0.5;
	color = mix(color, metal, smoothstep(soft, -soft, pressed)) * mix(1.0, 0.35, smoothstep(soft + 0.012, 0.0, abs(pressed)));
	vec2 line = abs(at);
	float frame = abs(length(max(line - FRAME + 0.06, 0.0)) - 0.06);
	color = mix(color, mix(GOLD_SHADE, GOLD_SHINE, light) + shine * 0.5, smoothstep(soft, 0.0, frame - 0.007));
	ALBEDO = mix(color, vec3(1.6), flash);
}
