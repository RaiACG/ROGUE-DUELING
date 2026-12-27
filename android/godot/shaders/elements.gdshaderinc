// The powers of the attributes as moving pictures behind a summoned ace (reveal.gdshader). Every one takes `p`, a place
// from the middle of the scene (-1 to 1 along the shorter side, y down), and the scene's age (0 to 1); most return how
// brightly it shines there: x its glow in the attribute's own colour, y the hot core that is nearly white.

const int EARTH = 1;
const int WATER = 2;
const int FIRE = 4;
const int WIND = 8;
const int RADIANT = 16; // Light, whose name the shader language keeps for itself
const int DARK = 32;
const int DIVINE = 64;
const float BEAMS = 13.0; // of light around the circle, and finer ones between them
const float FINE_BEAMS = 47.0;
const float HALO = 0.62; // the radius of the ring of light
const float ROCKS = 11.0; // side by side around the circle
const float BOLTS = 6.0;
const float BOLTS_A_SCENE = 13.0; // how often they strike anew

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + 1.0), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 3.7) * 0.3 + noise(p * 4.3 + 9.1) * 0.2;
}

// One wall of fire tongues in clear steps, like a drawn one: x how much of it is here, y its hot heart. It stands on the
// lower edge and is `high`.
vec2 fire_wall(vec2 p, float rise, float high) {
	float bend = (noise(vec2(p.x * 2.2, p.y * 1.6 + rise * 0.7)) - 0.5) * 0.34;
	float x = p.x + bend * smoothstep(1.0, 0.0, p.y);
	float tongue = noise(vec2(x * 4.6, p.y * 0.7 + rise)) * 0.7 + noise(vec2(x * 10.0 + 3.0, p.y * 1.3 + rise * 1.6)) * 0.3;
	float heat = tongue * 1.7 - max(1.0 - p.y, 0.0) / high * 0.95 - 0.08;
	float body = smoothstep(0.1, 0.13, heat) * 0.4 + smoothstep(0.32, 0.35, heat) * 0.3 + smoothstep(0.52, 0.55, heat) * 0.3;
	return vec2(body, smoothstep(0.74, 0.77, heat) * 0.55 + smoothstep(0.96, 0.99, heat) * 0.45);
}

// Two walls of fire leap up, one behind the other, higher at the sides than behind the monster.
vec2 flames(vec2 p, float age) {
	float sides = min(p.x * p.x, 2.0) * 0.35;
	vec2 behind = fire_wall(vec2(p.x * 0.8 + 5.0, p.y), age * 4.0, 1.9 + sides);
	vec2 before = fire_wall(p, age * 6.5, 1.15 + sides);
	float glow = smoothstep(-1.2, 1.2, p.y) * 0.14;
	return vec2(max(glow + behind.x * 0.32, before.x), before.y * smoothstep(1.9, 0.9, p.y));
}

// How near the seams of a net of cells `p` lies: 0 on a seam. The cells wander with `time`.
float net_seam(vec2 p, float time) {
	vec2 cell = floor(p);
	float nearest = 9.0;
	float second = 9.0;
	for (float i = -1.0; i <= 1.0; i++) {
		for (float j = -1.0; j <= 1.0; j++) {
			vec2 other = cell + vec2(i, j);
			vec2 wander = 0.5 + 0.38 * sin(time + TAU * vec2(hash(other), hash(other + 4.7)));
			float apart = length(p - other - wander);
			second = min(second, max(apart, nearest));
			nearest = min(nearest, apart);
		}
	}
	return second - nearest;
}

// Under a clear sea: nets of light in clean lines, near and far, and shafts that fall from the surface.
vec2 waters(vec2 p, float age) {
	float near_top = smoothstep(1.3, -1.1, p.y);
	vec2 sway = vec2(noise(p * 1.6 + age * 1.5), noise(p * 1.6 + 7.0 - age * 1.2)) * 0.7;
	float close = net_seam(p * vec2(1.7, 2.3) + sway + vec2(0.0, age * 0.8), age * 6.0);
	float away = net_seam(p * vec2(3.4, 4.8) + sway * 1.6 + 9.0, age * 5.0 + 2.0);
	float thick = mix(0.03, 0.12, noise(p * 2.2 + age));
	float lines = smoothstep(thick, thick * 0.4, close);
	float veil = smoothstep(0.45, 0.0, close);
	float fine = smoothstep(0.09, 0.03, away);
	float lean = p.x + p.y * 0.38;
	float shafts = smoothstep(0.45, 0.62, noise(vec2(lean * 2.6 + age * 0.5, 2.0))) * smoothstep(0.9, -0.9, p.y);
	float depth = smoothstep(0.35, 0.65, noise(vec2(p.x * 0.8 + age * 1.1, p.y * 2.2)));
	return vec2(0.16 + depth * 0.16 + veil * 0.22 + fine * 0.3 * near_top + shafts * 0.38 + lines * 0.4, lines * (0.25 + near_top * 0.65));
}

// Long blades of air that sweep across in a bow.
vec2 gusts(vec2 p, float age) {
	float bow = p.y + 0.32 * sin(p.x * 1.3 + 0.8 + age * 1.5) + p.x * 0.22;
	float wide = noise(vec2(p.x * 0.45 - age * 5.0, bow * 5.0));
	float fine = noise(vec2(p.x * 0.7 - age * 11.0 + 3.0, bow * 21.0));
	return vec2(smoothstep(0.4, 0.85, wide) * 0.8 + smoothstep(0.62, 0.9, fine) * 0.55, smoothstep(0.78, 0.95, fine) * 0.7);
}

// Splinters of rock around the monster with glowing seams between them; they are flung outwards.
vec2 rocks(vec2 p, float age) {
	float far = length(p);
	vec2 place = vec2(atan(p.y, p.x) / TAU * ROCKS, log(far + 0.05) * 1.9 - age * 0.9);
	vec2 cell = floor(place);
	float nearest = 9.0;
	float second = 9.0;
	vec2 owner = vec2(0.0);
	vec2 inside = vec2(0.0);
	for (float i = -1.0; i <= 1.0; i++) {
		for (float j = -1.0; j <= 1.0; j++) {
			vec2 other = cell + vec2(i, j);
			// Around the circle the cells close up: ROCKS of them make a full turn.
			vec2 same = vec2(mod(other.x, ROCKS), other.y);
			vec2 way = place - other - 0.1 - 0.8 * vec2(hash(same), hash(same + 4.7));
			float apart = length(way);
			if (apart < nearest) {
				second = nearest;
				nearest = apart;
				owner = same;
				inside = way;
			} else {
				second = min(second, apart);
			}
		}
	}
	float seam = second - nearest;
	// Each has a side toward the light and one in the shade, like broken stone.
	float turn = hash(owner + 1.3) * TAU;
	float lit = clamp(0.4 + dot(inside, vec2(cos(turn), sin(turn))) * 1.1, 0.03, 1.0);
	float stone = lit * lit * (0.35 + 0.8 * cloud(p * 6.0)) * smoothstep(0.02, 0.09, seam);
	float outside = smoothstep(0.1, 0.6, far);
	float glow = exp(-far * 1.1) * 2.2 * smoothstep(0.25, 0.7, cloud(p * 2.0 + age));
	return vec2(stone * 0.85 + exp(-seam * 14.0) * glow, exp(-seam * 30.0) * glow * 0.8) * outside;
}

// Smoke that crawls inwards, torn by lightning.
vec2 shadows(vec2 p, float age) {
	float far = length(p);
	vec2 crawl = p * (1.5 + age * 0.7);
	float smoke = cloud(crawl + cloud(crawl * 1.4 + age * 2.0) * 1.6);
	float bolts = 0.0;
	for (float bolt = 0.0; bolt < BOLTS; bolt++) {
		float strike = floor(age * BOLTS_A_SCENE + bolt / BOLTS);
		float since = fract(age * BOLTS_A_SCENE + bolt / BOLTS);
		float turn = (bolt + hash(vec2(strike, bolt)) * 0.9) / BOLTS * TAU;
		vec2 way = vec2(cos(turn), sin(turn));
		float along = dot(p, way);
		float jag = noise(vec2(along * 4.0, strike * 5.0 + bolt)) - 0.5 + (noise(vec2(along * 15.0, strike + bolt * 3.0)) - 0.5) * 0.35;
		float beside = abs(dot(p, vec2(-way.y, way.x)) + jag * 0.5 * min(along, 1.0));
		bolts += 0.011 / (beside + 0.004) * smoothstep(0.15, 0.4, along) * (1.0 - since) * step(0.4, hash(vec2(bolt, strike)));
	}
	bolts = min(bolts, 2.0);
	return vec2(smoothstep(0.4, 0.8, smoke) * 0.6 + bolts * 0.55, bolts * bolts * 0.35);
}

// One fan of beams: some broad, some thin, each with a clear edge.
float beams(float turn, float count, float seed) {
	float place = turn * count;
	float beam = mod(floor(place), count);
	float wide = mix(0.12, 0.46, hash(vec2(beam, seed)));
	float across = abs(fract(place) - 0.5);
	return smoothstep(wide, wide * 0.72, across) * mix(0.35, 1.0, hash(vec2(beam + 0.5, seed)));
}

// A sun rises behind the monster: fans of beams that turn against each other, and rings of light around it.
vec2 dawn(vec2 p, float age) {
	float far = length(p);
	float turn = atan(p.y, p.x) / TAU + 0.5;
	float broad = beams(turn + age * 0.05, BEAMS, 1.0);
	float fine = beams(turn - age * 0.04, FINE_BEAMS, 2.0);
	float reach = smoothstep(0.12, 0.5, far) * exp(-far * 0.55);
	float ring = HALO + age * 0.12;
	float halo = smoothstep(0.012, 0.004, abs(far - ring)) + 0.5 * smoothstep(0.006, 0.002, abs(far - ring * 1.12));
	float ticks = smoothstep(0.5, 0.42, abs(fract(turn * 72.0 + age * 2.0) - 0.5) * 2.0) * smoothstep(0.02, 0.012, abs(far - ring * 1.06));
	float sun = exp(-far * far * 5.0);
	return vec2(broad * reach * 0.75 + fine * broad * reach * 0.4 + sun * 0.7 + exp(-abs(far - ring) * 14.0) * 0.3,
			broad * fine * reach * 0.3 + (halo + ticks * 0.6) * 0.7 + sun * 0.35);
}

// The colour of the hot core.
vec3 core_of(int attribute, vec3 tint) {
	return attribute == FIRE ? vec3(1.0, 0.54, 0.1) : mix(tint, vec3(1.0), 0.6);
}

vec2 power_of(int attribute, vec2 p, float age) {
	switch (attribute) {
		case EARTH:
			return rocks(p, age);
		case WATER:
			return waters(p, age);
		case FIRE:
			return flames(p, age);
		case WIND:
			return gusts(p, age);
		case RADIANT:
		case DIVINE:
			return dawn(p, age);
		case DARK:
			return shadows(p, age);
	}
	return vec2(0.0);
}
