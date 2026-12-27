// A card with both its sides that turns over in space around its upright axis: the nearer edge looks taller, and light
// runs over the card as it comes round. The picture's own texture is the card's back.
shader_type canvas_item;

uniform sampler2D face : source_color, filter_linear_mipmap;
uniform float angle = 1.5708; // 0 shows the back, PI the face; seen from its edge there is nothing (Hud.warm_up)
uniform vec2 size = vec2(100.0, 146.0);

const float EYE = 2.4; // how far away it is seen from, in widths of the card
const float ROOM = 1.5; // around the card for its nearer edge, by the card's size
const float SHADE = 0.5; // on a card seen from its edge
const float GLEAM = 0.75;
const float GLEAM_WIDTH = 0.16;

varying vec2 at;

void vertex() {
	at = (UV - 0.5) * ROOM;
	VERTEX = (at + 0.5) * size;
}

void fragment() {
	float across = cos(angle);
	float depth = sin(angle);
	float x = at.x * EYE / (EYE * across - at.x * depth);
	float y = at.y * (EYE + x * depth) / EYE;
	bool turned = across < 0.0;
	vec2 spot = vec2(turned ? 0.5 - x : 0.5 + x, y + 0.5);
	vec2 inside = min(spot, 1.0 - spot);
	vec2 soft = max(fwidth(spot), vec2(1e-4));
	vec3 color = (turned ? textureGrad(face, spot, dFdx(spot), dFdy(spot))
			: textureGrad(TEXTURE, spot, dFdx(spot), dFdy(spot))).rgb;
	// The band of light crosses the card once during the whole turn.
	float band = (spot.x + spot.y * 0.35 - mix(-0.4, 1.7, angle / PI)) / GLEAM_WIDTH;
	color = color * (1.0 - SHADE * depth) + GLEAM * depth * exp(-band * band);
	vec2 edge = clamp(inside / soft + 0.5, 0.0, 1.0);
	COLOR = vec4(color, COLOR.a * edge.x * edge.y);
}
