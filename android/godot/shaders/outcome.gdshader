// The end of a duel: the winner's artwork behind a slanted blade of metal, rising out of the dark. After a victory rays of
// light turn behind the words and gold dust rises; after a defeat the colours drain away and glass cracks over it.
shader_type canvas_item;

#include "res://shaders/noise.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap, hint_default_transparent;
uniform vec4 window = vec4(0.0, 0.0, 1.0, 1.0);
uniform float cut = 0.0; // 1 for a duelist cut out of their background
uniform vec4 tint : source_color = vec4(1.0, 0.75, 0.3, 1.0);
uniform vec2 size = vec2(900.0, 600.0);
uniform float open = 1.0; // how far the pane has come in, 0 to 1
uniform float lost = 0.0;

const float SLANT = 0.12;
const float EDGE_WIDE = 0.48; // where the blade stands, as a share of the display
const float EDGE_TALL = 0.42;
const float CARD_MIDDLE = 0.24; // of the artwork down an upright display
const float FIGURE_MIDDLE = 0.32; // of a duelist, whose head is at the top of the picture
const float LINES = 130.0;
const float DRAWN_RATE = 10.0; // new drawings of the lines in a second
const float SHADE = 0.34; // how far the dark reaches over the artwork, as a share of the display's longer side
const float BLADE = 5.0; // half the width of the metal edge, in points
const float DUST_CELL = 58.0;
const float RAYS = 9.0;
// On a very wide display all is laid out in its middle, where its buttons are (Desktop.WIDEST), and the artwork passes
// over into a blur beyond it.
const float WIDEST = 2.0; // by the height, as below
const float LARGEST = 1.12;
const float WHOLE = 0.97; // there the artwork is seen whole, farther from the blade
const float WHOLE_MIDDLE = 0.82;
const float BLUR = 6.5;
const float MELT = 0.2; // the share of the artwork that passes over
const vec3 INK = vec3(0.012, 0.014, 0.03);

vec2 random(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float speed_lines(vec2 from) {
	float turn = (atan(from.y, from.x) / TAU + 0.5) * LINES;
	vec2 chance = random(vec2(mod(floor(turn), LINES), floor(TIME * DRAWN_RATE)));
	float grown = clamp((length(from) - mix(0.42, 0.85, chance.x)) / 0.6, 0.0, 1.0);
	return smoothstep(grown * 0.5, grown * 0.5 - 0.14, abs(fract(turn) - 0.5)) * step(0.45, chance.y) * step(0.001, grown);
}

// How close a crack is: the borders between random cells.
float cracks(vec2 p) {
	vec2 cell = floor(p);
	float best = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 at = cell + vec2(float(x), float(y));
			float away = distance(at + random(at), p);
			second = min(second, max(away, best));
			best = min(best, away);
		}
	}
	return smoothstep(0.035, 0.0, second - best);
}

void fragment() {
	bool tall = size.y > size.x;
	vec2 at = UV * size;
	vec2 stage = vec2(tall ? size.x : min(size.x, size.y * WIDEST), size.y);
	bool wide = size.x > stage.x;
	vec2 place = 0.5 + (UV - 0.5) * size / stage;
	// The pane's edge: the page before it is ink, where words and buttons stand.
	float edge = tall ? (EDGE_TALL - UV.y - (UV.x - 0.5) * SLANT) * size.y : (place.x - EDGE_WIDE + (UV.y - 0.5) * SLANT) * stage.x;
	edge -= (1.0 - open) * max(size.x, size.y);
	// The artwork fills the pane.
	vec2 middle = tall ? vec2(0.5, mix(CARD_MIDDLE, FIGURE_MIDDLE, cut)) : vec2(wide ? WHOLE_MIDDLE : 0.74, 0.5);
	float reach = tall ? max(size.x, size.y * 0.62) : max(size.y, min(size.x * 0.72, size.y * LARGEST));
	reach = wide ? size.y * WHOLE : reach;
	vec2 on_art = (place - middle) * stage / reach / (1.04 + 0.03 * sin(TIME * 0.35)) + 0.5;
	vec2 spot = window.xy + clamp(on_art, vec2(0.004), vec2(0.996)) * window.zw;
	vec4 art = texture(picture, spot);
	if (wide) {
		vec2 mirrored = 1.0 - abs(1.0 - abs(mod(on_art, 2.0)));
		vec3 around = textureLod(picture, window.xy + clamp(mirrored, 0.02, 0.98) * window.zw, BLUR).rgb * 0.6;
		art.rgb = mix(art.rgb, around, smoothstep(0.5 - MELT, 0.5, abs(on_art.x - 0.5)) * (1.0 - cut));
	}
	float inside = step(abs(spot.x - 0.5), 0.5) * step(abs(on_art.x - 0.5), 0.5) * step(abs(on_art.y - 0.5), 0.5);
	vec2 from = (place - middle) * stage / size.y;
	vec3 ground = tint.rgb * (0.65 * exp(-dot(from, from) * 2.6) + 0.08);
	vec3 color = mix(art.rgb, mix(ground, art.rgb, art.a * inside), cut);
	float grey = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(color, mix(vec3(0.03, 0.04, 0.09), vec3(0.62, 0.68, 0.85), grey), lost * 0.82);
	color += (tint.rgb * 0.5 + vec3(0.4)) * speed_lines(from) * (1.0 - lost) * 0.35;
	float crack = cracks(from * 2.6 + 4.0) * lost * smoothstep(0.1, 0.9, length(from) + 0.25);
	color += crack * vec3(0.35, 0.42, 0.6);
	// The dark flows in from the edge like smoke.
	float reached = edge / (SHADE * max(stage.x, stage.y));
	float smoke = clouds(vec3(at / size.y * 3.2, TIME * 0.09)) * 0.7 + clouds(vec3(at / size.y * 8.0, TIME * 0.16)) * 0.3;
	color *= mix(1.0, smoothstep(0.0, 1.0, reached + (smoke - 0.5) * 1.1), smoothstep(1.4, 0.7, reached));
	color += tint.rgb * exp(-max(reached, 0.0) * 5.5) * smoke * 0.4;
	color *= 1.0 - 0.35 * smoothstep(0.35, 0.95, length((UV - 0.5) * vec2(1.0, 0.9)));
	// The page: ink with the light of the words' colour.
	vec2 words = (place - (tall ? vec2(0.5, 0.53) : vec2(0.24, 0.3))) * stage / size.y;
	float turn = atan(words.y, words.x) / TAU;
	float rays = pow(0.5 + 0.5 * sin(turn * TAU * RAYS + TIME * 0.12) * sin(turn * TAU * (RAYS - 4.0) - TIME * 0.07), 2.0);
	float halo = exp(-dot(words, words) * 5.0);
	vec3 page = INK + tint.rgb * (halo * 0.2 + rays * exp(-length(words) * 2.4) * 0.2 * (1.0 - lost)) + tint.rgb * 0.12 * exp(edge / 180.0);
	color = mix(page, color, smoothstep(-0.7, 0.7, edge));
	// Dust that rises and twinkles, on the page and before the artwork.
	vec2 drift = (at + vec2(sin(TIME * 0.4 + at.y * 0.01) * 6.0, TIME * 16.0)) / DUST_CELL;
	vec2 chance = random(floor(drift));
	float mote = smoothstep(0.045, 0.0, length(fract(drift) - 0.25 - 0.5 * chance)) * step(0.62, chance.x);
	color += mix(tint.rgb, vec3(1.0), 0.4) * mote * (0.55 + 0.45 * sin(TIME * 2.0 + chance.y * 30.0)) * (1.0 - lost) * 0.9;
	// The blade: a ridge of metal with a light that runs along it, and a fine line beside it.
	float ridge = clamp(edge / BLADE, -1.0, 1.0);
	float along = tall ? UV.x : UV.y;
	float gleam = exp(-pow((fract(along * 0.5 - TIME * 0.12) - 0.5) * 9.0, 2.0));
	vec3 metal = tint.rgb * mix(0.16, 0.75, smoothstep(0.1, -0.2, ridge)) + mix(tint.rgb, vec3(1.0), 0.7) * (smoothstep(0.3, 0.0, abs(ridge)) + gleam * 0.8) * 0.8;
	color += tint.rgb * exp(-abs(edge) * 0.06) * (0.18 + 0.4 * gleam);
	color = mix(color, metal, smoothstep(BLADE + 0.7, BLADE - 0.7, abs(edge)));
	color = mix(color, tint.rgb * 0.55, smoothstep(1.2, 0.4, abs(edge + BLADE * 2.6)));
	// The table shows through the page until the pane is there.
	COLOR = vec4(color, max(smoothstep(-0.7, 0.7, edge), smoothstep(0.3, 1.0, open) * 0.96));
}
