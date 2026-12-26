// The powers of the attributes as moving pictures behind a summoned ace (reveal.gdshader). Every one takes `p`, a place
// from the middle of the scene (-1 to 1 along the shorter side, y down), and the scene's age (0 to 1); most return how
// brightly it shines there: x its glow in the attribute's own colour, y the hot core that is nearly white.

const int EARTH = 1;
const int WATER = 2;
const int FIRE = 4;
const int WIND = 8;
const int DARK = 32;
const float WAVES = 5.0;
const float WAVE_CALM = 0.005; // the smaller, the finer the nets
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

// Tongues of fire that lick up from below, higher at the sides than behind the monster.
vec2 flames(vec2 p, float age) {
	float rise = age * 7.0;
	float bend = (noise(vec2(p.x * 1.4, p.y * 1.1 + rise * 0.6)) - 0.5) * 0.7;
	float tongues = cloud(vec2((p.x + bend) * 2.6, p.y * 1.05 + rise));
	float inner = cloud(vec2((p.x - bend) * 5.5 + 7.0, p.y * 2.0 + rise * 1.7));
	float high = 1.05 - p.y - min(abs(p.x), 1.4) * 0.55;
	float heat = tongues * 1.9 - high * 0.62;
	float body = smoothstep(0.1, 0.45, heat);
	// Darker lanes run up between the tongues; their hearts are hot.
	float lanes = smoothstep(0.25, 0.7, inner);
	float core = smoothstep(0.35, 1.25, heat) * lanes;
	return vec2(body * (0.12 + lanes * 0.85), core * core * 1.1);
}

// Nets of light that sway as on the ground of a clear sea, brighter toward its surface.
vec2 waters(vec2 p, float age) {
	vec2 spot = mod(p * 3.0, TAU) - 250.0;
	vec2 sway = spot;
	float bright = 1.0;
	for (float wave = 1.0; wave <= WAVES; wave++) {
		float time = (age * 3.2 + 9.0) * (1.0 - 3.5 / wave);
		sway = spot + vec2(cos(time - sway.x) + sin(time + sway.y), sin(time - sway.y) + cos(time + sway.x));
		bright += 1.0 / length(spot / vec2(sin(sway.x + time), cos(sway.y + time)) * WAVE_CALM);
	}
	float net = min(pow(abs(1.17 - pow(bright / WAVES, 1.4)), 8.0), 1.3);
	float swell = cloud(vec2(p.x * 0.7 + age * 1.1, p.y * 2.4 + sin(p.x * 2.0 + age * 5.0) * 0.4));
	float near_top = smoothstep(1.3, -1.1, p.y);
	return vec2(smoothstep(0.25, 0.8, swell) * 0.45 + net * (0.3 + near_top * 0.7), net * net * (0.1 + near_top * 0.6));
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

// The colour of the hot core.
vec3 core_of(int attribute, vec3 tint) {
	return attribute == FIRE ? vec3(1.0, 0.62, 0.12) : mix(tint, vec3(1.0), 0.6);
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
		case DARK:
			return shadows(p, age);
	}
	return vec2(0.0);
}
