// A card's finish, for the cards on the table (card_face.gdshader) and flat ones (card_flat.gdshader): glossy and royal
// foil, and for a royal card an artwork that lives. The artwork is one picture; its outline (alpha: the monster) tells
// where the monster is. It breathes and shifts against what is behind it, which flows; `behind` continues the background
// where the monster hid it.

uniform float foil = 0.0; // 0 basic, 1 glossy, 2 royal
uniform float living = 0.0; // how strongly the artwork moves
uniform bool outlined = false; // whether there is an outline
uniform sampler2D outline : filter_linear_mipmap, repeat_disable;
// The artwork's window on the card and the outline's place, as shares of the card: left, top, width, height.
uniform vec4 art_window = vec4(0.1181, 0.1814, 0.7651, 0.5241);
uniform vec4 outline_window = vec4(0.1218, 0.1899, 0.7565, 0.5139);
// The background where the monster hides it, in the outline's place; alpha: where that is.
uniform sampler2D behind : source_color, filter_linear_mipmap, repeat_disable;
uniform bool layered = false; // whether there is a `behind`
// Some monsters come in layers that a skeleton moves (tools/godot/card_parts.py and card_rig.py).
uniform bool rigged = false;
uniform sampler2D parts : source_color, filter_linear_mipmap, repeat_disable; // the layers, far to near
uniform sampler2D film : filter_linear, repeat_disable; // where to look in each layer, step by step; blue: light on it
// The movement a player drew (card_motion.gd): the way of its swing at the middle and a quarter of a swing later.
uniform bool swung = false;
uniform sampler2D swing : filter_linear, repeat_disable;
uniform vec4 swing_window = vec4(0.0, 0.0, 1.0, 1.0); // the whole picture's place, as shares of the card
uniform float swing_strength = 1.0;
const int MOST_GLOWS = 8;
uniform int glow_count = 0;
uniform vec2 glows[MOST_GLOWS]; // places that shine, and how large, as shares of the picture
uniform vec2 glow_size = vec2(0.05);
// How far a small card on the field is awake: its artwork moves enough to see.
uniform float awake = 0.0;
uniform float phase = 0.0;
uniform bool framed = true; // whether the artwork has a border, which shines in gold on a royal card

const float NEAR_SHIFT = 0.05;
const float FLOW = 0.02;
const float BREATH = 0.011;
const float SWAY = 0.012;
const float WAVE = 0.006;
// The moved artwork is a little larger than its window, so that no edge shows.
const float MARGIN = 0.92;
const float AWAKE_MARGIN = 0.9;
// An awake card's motion, as a multiple of a large one's. It breathes mostly downwards, so that the upper edge does not cut off its head.
const float HEAD_ROOM = 0.6;
const float BOLD = 2.4;
// A soft outline has no seams: near and far parts pull on each other like cloth.
const float SOFT = 4.0;

const float SWING = 1.45; // how fast it swings
const float GUST = 0.25; // how much stronger and weaker it gets by itself
const float SWUNG_BODY = 0.5; // what is left of the common sway beside it
const float SWING_BOLD = 1.3;
const vec3 GLOW_WHITE = vec3(0.06); // what a shining place has besides its own colour

const int LAYERS = 4;
const float PART_COLUMNS = 2.0;
const float PART_CRISP = -1.0; // keeps the layers sharp on small cards
const vec2 FILM_CELLS = vec2(4.0, 48.0); // layers, steps
const float FILM_CELL = 40.0; // its places
const float LOOP = 6.5; // seconds
const float RIG_BOLD = 1.35; // how much farther an awake card on the field moves
const float DEPTHS[LAYERS] = {0.1, 0.5, 0.8, 1.3}; // how far each layer shifts as the card turns
const vec2 SHADE_FROM = vec2(-0.012, -0.022);
const vec3 SHADE = vec3(0.3, 0.5, 0.68); // what a near layer leaves of the colours behind it
const float SHADE_BLUR = 3.5;
const vec3 BREATH_LIGHT = vec3(0.55, 0.85, 1.0);

vec3 rainbow(float at) {
	return 0.5 + 0.5 * cos(TAU * (at + vec3(0.0, 0.33, 0.67)));
}

float grain(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

float smooth_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(vec2(0.0), vec2(1.0), fract(at));
	return mix(
			mix(grain(cell), grain(cell + vec2(1.0, 0.0)), part.x),
			mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0, 1.0)), part.x), part.y);
}

// A place in the artwork's window as one on the outline.
vec2 on_outline(vec2 at) {
	return clamp((art_window.xy + at * art_window.zw - outline_window.xy) / outline_window.zw, 0.004, 0.996);
}

vec3 artwork(sampler2D card, vec2 at) {
	return texture(card, art_window.xy + clamp(at, 0.004, 0.996) * art_window.zw).rgb;
}

float monster(vec2 at, float blur) {
	if (!outlined) {
		// Without an outline the middle counts as near.
		return smoothstep(0.75, 0.1, length((at - vec2(0.5, 0.55)) * vec2(1.0, 0.8)));
	}
	return textureLod(outline, on_outline(at), blur).a;
}

// Specks of light that rise through the artwork, before and behind the monster.
float sparks(vec2 at, float layer, float time) {
	vec2 field = at * mix(vec2(7.0, 5.0), vec2(4.0, 3.0), awake) * (1.0 + layer * 0.6) + vec2(layer * 3.7, time * (0.35 + layer * 0.2));
	vec2 cell = floor(field);
	float luck = grain(cell + layer * 17.0);
	vec2 middle = vec2(0.5) + 0.3 * vec2(sin(time * 1.3 + luck * 40.0), cos(time * 0.9 + luck * 70.0));
	float size = mix(0.03, 0.1, fract(luck * 91.0));
	float glow = size * size / (dot(fract(field) - middle, fract(field) - middle) + 0.0006);
	return step(0.55, luck) * min(glow, 3.0) * smoothstep(0.5, 0.25, length(fract(field) - 0.5)) * (0.6 + 0.4 * sin(time * 5.0 + luck * 90.0));
}

// The main colour of the artwork, as light.
vec3 scene_tint(sampler2D card) {
	vec3 tint = textureLod(card, art_window.xy + 0.5 * art_window.zw, 7.0).rgb;
	return pow(tint / max(max(tint.r, max(tint.g, tint.b)), 0.01), vec3(2.6));
}

// Half seen parts of a monster belong to it or to the scene, or they would show twice.
float firm(float shape) {
	return smoothstep(0.3, 0.6, shape);
}

// Fire, lightning and all that shines in strong colours flickers.
vec3 alight(vec3 color, vec2 place, float time, float amount) {
	float strong = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
	return color + color * strong * (smooth_noise(place * 6.0 + vec2(0.0, time * 1.4)) - 0.35) * 1.1 * amount;
}

// How far a place of the artwork has swung from where it lies in the picture.
vec2 swing_at(vec2 place, float time) {
	vec2 at = (art_window.xy + place * art_window.zw - swing_window.xy) / swing_window.zw;
	vec4 way = textureLod(swing, at, 0.0);
	return (way.xy * cos(time * SWING) + way.zw * sin(time * SWING)) * swing_window.zw / art_window.zw;
}

// Light that wells up at the places the player chose and moves along with them; `from`: a place of the picture.
vec3 glowing(sampler2D card, vec2 from, vec3 color, float time) {
	vec2 at = (art_window.xy + from * art_window.zw - swing_window.xy) / swing_window.zw;
	vec3 light = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		vec2 away = (at - glows[i]) * vec2(1.0, glow_size.y / glow_size.x) / vec2(glow_size.x);
		vec3 own = textureLod(card, swing_window.xy + glows[i] * swing_window.zw, 2.0).rgb;
		own = pow(own / max(max(own.r, max(own.g, own.b)), 0.05), vec3(1.8)) + GLOW_WHITE;
		light += own * exp(-dot(away, away)) * (0.65 + 0.35 * sin(time * 2.2 + float(i) * 0.7));
	}
	return light * (0.45 + color * 0.6);
}

// How the monster is moved at a place of the artwork: it sways from its foot and breathes; hair and cloth at its rim wave
// a little more.
vec2 body_motion(vec2 place, vec2 lean, float time) {
	float near = monster(place, SOFT);
	float height = 1.0 - place.y;
	vec2 body = vec2(sin(time * 1.25 + place.y * 2.5) * SWAY * height, (sin(time * 1.7) - HEAD_ROOM * awake) * BREATH * (0.35 + height));
	float rim = near * (1.0 - near) * 4.0;
	body += vec2(sin(time * 2.1 + place.y * 11.0 + place.x * 5.0), cos(time * 1.8 + place.x * 9.0)) * WAVE * rim * height;
	body *= mix(1.0, BOLD, awake);
	if (swung) {
		float force = swing_strength * mix(1.0, SWING_BOLD, awake) * (1.0 + GUST * sin(time * 0.53));
		// Looked up once more from where it came: what is seen here has moved here.
		vec2 swing_here = swing_at(place - swing_at(place, time) * force, time) * force;
		body = body * SWUNG_BODY - swing_here;
	}
	return body - lean * NEAR_SHIFT * 0.5 * (1.0 - 0.7 * awake);
}

vec3 film_at(int layer, float step_shown, vec2 place) {
	vec2 cell = vec2(float(layer), mod(step_shown, FILM_CELLS.y));
	return textureLod(film, (cell + clamp(place, 0.5 / FILM_CELL, 1.0 - 0.5 / FILM_CELL)) / FILM_CELLS, 0.0).rgb;
}

vec2 on_part(int layer, vec2 place) {
	vec2 cell = vec2(float(layer % 2), float(layer / 2));
	return (cell + clamp(place, 0.004, 0.996)) / PART_COLUMNS;
}

// Lays the layers of a rigged monster over `back`; the alpha tells where it is.
vec4 rigged_monster(vec3 back, vec2 at, vec2 lean, float time) {
	vec2 place = (art_window.xy + at * art_window.zw - outline_window.xy) / outline_window.zw;
	float now = fract(time / LOOP) * FILM_CELLS.y;
	vec4 seen = vec4(back, 0.0);
	for (int i = 0; i < LAYERS; i++) {
		vec3 moved = mix(film_at(i, floor(now), place), film_at(i, floor(now) + 1.0, place), fract(now));
		vec2 from = place + moved.xy * mix(1.0, RIG_BOLD, awake) - lean * NEAR_SHIFT * 0.5 * DEPTHS[i];
		float shade = textureLod(parts, on_part(i, from + SHADE_FROM), SHADE_BLUR).a;
		seen.rgb *= mix(vec3(1.0), SHADE, shade * seen.a * 0.75);
		vec4 part = texture(parts, on_part(i, from), PART_CRISP);
		seen = mix(seen, vec4(part.rgb, 1.0), part.a);
		seen.rgb += BREATH_LIGHT * moved.z * mix(0.35, 1.0, part.a) * (0.4 + part.rgb);
	}
	return seen;
}

// The artwork at `at` (0 to 1 in its window), alive. `lean`: how far the card is turned away, sideways and up.
vec3 living_art(sampler2D card, vec2 at, vec2 lean, float time) {
	vec2 place = 0.5 + (at - 0.5) * mix(MARGIN, AWAKE_MARGIN, awake);
	float near = monster(place, SOFT);
	float height = 1.0 - place.y;
	vec2 body = body_motion(place, lean, time);
	// The scene behind it: it shifts the other way and flows.
	vec2 stream = vec2(
			smooth_noise(place * 5.0 + vec2(time * 0.35, time * 0.55)),
			smooth_noise(place * 5.0 + vec2(7.3 - time * 0.3, time * 0.6)));
	vec2 scene = lean * NEAR_SHIFT * 0.5 + (stream - 0.5) * 2.0 * FLOW * mix(1.0, BOLD, awake);
	vec3 color;
	float shape;
	if (layered) {
		vec2 far = place + scene;
		vec4 hidden = texture(behind, on_outline(far));
		vec3 back = mix(artwork(card, far), hidden.rgb, hidden.a);
		if (rigged) {
			vec4 seen = rigged_monster(alight(back, place, time, 1.0), place, lean, time);
			color = seen.rgb;
			shape = seen.a;
		} else {
			shape = firm(texture(outline, on_outline(place + body)).a);
			color = mix(alight(back, place, time, 1.0), alight(artwork(card, place + body), place, time, 0.45), shape);
		}
	} else {
		// One picture for both: they pull on each other like cloth.
		vec2 from = place + mix(scene, body, near);
		shape = monster(from, 0.0);
		color = alight(artwork(card, from), place, time, 1.0 - shape * 0.55);
	}
	if (glow_count > 0 && swung) {
		color += glowing(card, place + body, color, time);
	}
	// The scene's own colour, as light for everything that glows in it.
	vec3 light = mix(scene_tint(card), vec3(1.0), 0.25);
	color += light * sparks(at + lean * 0.05, 0.0, time) * 0.8 * (1.0 - shape);
	// Few pass before the monster, and none before its upper half, where its face is.
	color += light * sparks(at - lean * 0.09, 1.0, time) * 0.7 * (1.0 - shape * smoothstep(0.85, 0.55, at.y));
	// A light passes along the monster's edge.
	if (outlined && !rigged) {
		vec2 from = place + body;
		float edge = shape * clamp(1.0 - monster(from + vec2(-0.012, 0.015), 3.5), 0.0, 1.0);
		float pass = smoothstep(0.35, 0.0, abs(fract(time * 0.13) * 2.4 - 0.7 - place.x * 0.7 - height * 0.3));
		color += light * edge * (0.08 + 0.55 * pass);
	}
	return color;
}

// Small stars that light up one after the other as the card turns.
float glints(vec2 uv, float turn, float time) {
	vec2 field = uv * vec2(17.0, 24.8);
	vec2 cell = floor(field);
	float luck = grain(cell);
	vec2 off = fract(field) - 0.5 - 0.3 * vec2(luck - 0.5, fract(luck * 57.0) - 0.5);
	float rays = 0.0035 / (abs(off.x * off.y) * 6.0 + dot(off, off) + 0.004);
	float lit = pow(max(sin((luck * 9.0 + turn * 0.9 + time * 0.16) * TAU), 0.0), 14.0);
	return min(rays, 1.0) * lit * smoothstep(0.5, 0.2, length(off)) * step(0.35, luck);
}

// The whole card's colour at `uv`. `card`: its picture.
vec3 finished(sampler2D card, vec2 uv, vec2 lean, float clock) {
	float time = clock + phase;
	vec2 at = (uv - art_window.xy) / art_window.zw;
	bool inside = all(greaterThan(at, vec2(0.0))) && all(lessThan(at, vec2(1.0)));
	vec3 color = texture(card, uv).rgb;
	if (living > 0.0 && inside) {
		color = mix(color, living_art(card, at, lean, time), living);
	}
	if (foil <= 0.0) {
		return color;
	}
	float royal = clamp(foil - 1.0, 0.0, 1.0);
	float bright = dot(color, vec3(0.3, 0.6, 0.1));
	float turn = lean.x * 0.9 + lean.y * 0.6;
	// Gloss: a broad and a narrow streak of light that travel with the angle.
	float across = uv.x + uv.y * 0.55;
	float sheet = fract(across * 0.55 - time * 0.07 - turn * 0.6);
	float streak = smoothstep(0.11, 0.0, abs(sheet - 0.5)) * 0.5 + smoothstep(0.018, 0.0, abs(sheet - 0.66)) * 0.8;
	color += (0.1 + bright) * streak * mix(vec3(0.3, 0.33, 0.4), vec3(0.42, 0.36, 0.26), royal);
	// Foil: colours of the rainbow, strongest on the frame of a royal card and quiet on its artwork.
	float bands = pow(0.5 + 0.5 * sin((uv.x * 1.2 + uv.y * 0.9 + turn * 1.6 + time * 0.05) * TAU), 3.0);
	vec3 colors = rainbow(uv.y * 0.9 + uv.x * 0.5 + turn + time * 0.04);
	color += colors * bands * (0.12 + bright * 0.5) * mix(0.1, inside ? 0.12 : 0.4, royal);
	if (royal > 0.0) {
		color += mix(colors, vec3(1.0, 0.92, 0.7), 0.6) * glints(uv, turn, time) * (inside ? 0.0 : 0.8) * royal;
		// The artwork's border shines in gold.
		vec2 out_by = max(-at, at - 1.0) * art_window.zw * vec2(1.0, 1.4576);
		float border = max(out_by.x, out_by.y);
		float rim = inside || !framed ? 0.0 : smoothstep(0.017, 0.006, border);
		float shine = 0.55 + 0.45 * sin((uv.x - uv.y) * 9.0 + time * 1.1 + turn * 6.0);
		color = mix(color, vec3(1.0, 0.78, 0.36) * (0.55 + 0.75 * shine), rim * 0.85 * royal);
	}
	return color;
}
