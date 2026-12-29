// Two artworks crash together along a lightning-bright diagonal (age 0 to 1): the player's from the left or below, the
// CPU's from the right or above.
shader_type canvas_item;

uniform sampler2D near : source_color, filter_linear_mipmap, hint_default_transparent;
uniform sampler2D far : source_color, filter_linear_mipmap, hint_default_transparent;
uniform vec4 near_window = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 far_window = vec4(0.0, 0.0, 1.0, 1.0);
// 1 for a duelist cut out of their background, who stands in coloured light instead.
uniform float near_cut = 0.0;
uniform float far_cut = 0.0;
uniform vec2 size = vec2(900.0, 600.0);
uniform float age = 0.0;

const vec3 BLUE = vec3(0.15, 0.55, 1.0);
const vec3 RED = vec3(1.0, 0.2, 0.25);
const float RAYS = 17.0;
const float DISC = 0.33;
// Down an upright display: the upper duelist's head stays on it.
const float NEAR_MIDDLE = 0.76;
const float FAR_MIDDLE = 0.32;
// On a very wide display the artworks stay whole and move together; beside them they go on, blurred.
const float LARGEST = 1.1; // by the height
const float WIDEST = 1.9;
const float BLUR = 6.5;
const float MELT = 0.2; // the share at each side of an artwork that passes over into the blur
const float FEET = 0.88; // from here down a figure melts away
const float SIDES = 0.42; // and from here to the sides

// What a duelist without a background stands before: rays that turn slowly around a disc of light, dark at the edges.
vec3 backdrop(vec3 light, vec2 p) {
	float away = length(p);
	float turn = atan(p.y, p.x);
	float rays = pow(0.5 + 0.5 * sin(turn * RAYS + TIME * 0.3 + sin(turn * 5.0) * 1.5), 3.0) * smoothstep(0.1, 0.45, away);
	vec3 color = light * light * mix(0.55, 0.05, smoothstep(0.1, 0.85, away));
	color += light * rays * 0.3 * smoothstep(1.0, 0.3, away);
	color += light * 0.3 * smoothstep(DISC, DISC - 0.01, away);
	float rings = smoothstep(0.004, 0.0, abs(away - DISC)) + 0.5 * smoothstep(0.003, 0.0, abs(away - DISC - 0.04));
	return color + mix(light, vec3(1.0), 0.5) * rings * 0.5;
}

vec3 artwork(sampler2D picture, vec4 window, float cut, vec3 light, vec2 at) {
	vec2 inside = clamp(at, vec2(0.01), vec2(0.99));
	vec2 spot = window.xy + inside * window.zw;
	vec4 color = texture(picture, spot);
	vec2 mirrored = 1.0 - abs(1.0 - abs(mod(at, 2.0)));
	vec3 around = textureLod(picture, window.xy + clamp(mirrored, 0.02, 0.98) * window.zw, BLUR).rgb * 0.55;
	color.rgb = mix(color.rgb, around, smoothstep(size.x > size.y * WIDEST ? 0.5 - MELT : 0.49, 0.5, abs(at.x - 0.5)) * (1.0 - cut));
	float shown = color.a * step(abs(spot.x - 0.5), 0.5) * step(abs(at.x - 0.5), 0.5) * step(abs(at.y - 0.5), 0.5);
	shown *= smoothstep(1.0, FEET, at.y) * smoothstep(0.5, SIDES, abs(at.x - 0.5));
	vec3 stage = backdrop(light, at - vec2(0.5, 0.42));
	return mix(color.rgb, mix(stage, color.rgb, shown), cut);
}

void fragment() {
	bool tall = size.y > size.x;
	float along = tall ? 1.0 - UV.y : UV.x;
	float across = tall ? UV.x : UV.y;
	float jag = 0.006 * sin(across * 70.0 + floor(TIME * 24.0) * 2.4) * sin(across * 31.0 - floor(TIME * 24.0));
	float side = along + (across - 0.5) * 0.22 - 0.5 + jag;
	float arrive = 1.0 - pow(1.0 - clamp(age / 0.2, 0.0, 1.0), 3.0);
	float slide = (1.0 - arrive) * 0.9 + (1.0 - age) * 0.05;
	// Each half shows its picture's middle, as wide as the longer side needs.
	vec2 middle = tall ? vec2(0.5, side < 0.0 ? NEAR_MIDDLE : FAR_MIDDLE) : vec2(0.5 + (side < 0.0 ? -0.25 : 0.25) * min(1.0, WIDEST * size.y / size.x), 0.5);
	float reach = tall ? max(size.x, size.y * 0.6) : max(size.y, min(size.x * 0.6, size.y * LARGEST));
	vec2 at = (UV - middle) * size / reach;
	vec2 push = tall ? vec2(0.0, slide) : vec2(-slide, 0.0);
	vec3 art = side < 0.0 ? artwork(near, near_window, near_cut, BLUE, at - push + 0.5) : artwork(far, far_window, far_cut, RED, at + push + 0.5);
	vec3 tint = side < 0.0 ? BLUE : RED;
	vec3 color = art * mix(vec3(1.0), tint, 0.18) + tint * 0.12 * (1.0 - abs(across - 0.5));
	color *= step(slide - 0.05, 0.5 - abs(along - 0.5) + abs(side) + 0.4) * arrive;
	float seam = abs(side);
	color += mix(tint, vec3(1.0), 0.6) * smoothstep(0.012, 0.0, seam) * 1.6 * arrive;
	color += tint * exp(-seam * 22.0) * 0.8 * arrive;
	color += vec3(1.0) * exp(-abs(age - 0.27) * 26.0) * 0.8;
	// Everything turns white before the table appears.
	color = mix(color, vec3(1.0), smoothstep(0.93, 1.0, age));
	COLOR = vec4(color, 1.0);
}
