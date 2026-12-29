// The stage of a summoned ace: over the storm of its attribute (storm.gdshader) and the darkened table, a monster that does
// not come out of its card is shown in a slanted pane with edges of light, and the scene darkens toward the title.
shader_type canvas_item;

uniform sampler2D storm : filter_linear;
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform vec4 window = vec4(0.0, 0.0, 1.0, 1.0); // of the artwork on the picture
uniform vec2 size = vec2(951.0, 669.0);
uniform vec4 tint : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform float age = 0.0; // 0 to 1 over the whole scene
uniform float open = 1.0;
uniform float pane = 1.0; // how clearly the pane is seen; 0: none, the monster stands there itself
uniform vec2 edges = vec2(0.16, 0.84); // of the pane, along the display's longer side
uniform float stage = 1.0; // the share of a very wide display, in its middle, that all is laid out in
uniform float mirrored = 0.0; // 1: the opponent's turns the other way

const float LEAN = 0.16;
const float TITLE_SHADE = 0.8; // how dark the scene is where the title stands
const vec3 NIGHT = vec3(0.01, 0.01, 0.028);

vec3 art(vec2 at) {
	return texture(picture, window.xy + clamp(at, vec2(0.01), vec2(0.99)) * window.zw).rgb;
}

void fragment() {
	bool tall = size.y > size.x;
	vec2 place = vec2(0.5 + (UV.x - 0.5) / stage, UV.y);
	vec4 ground = texture(storm, UV);
	vec3 color = ground.rgb;
	float shade = ground.a;
	if (pane > 0.0) {
		float along = tall ? UV.y + (UV.x - 0.5) * LEAN : place.x + (UV.y - 0.5) * LEAN * mix(-1.0, 1.0, mirrored); // its foot leans away from the title
		float centre = (edges.x + edges.y) * 0.5;
		vec2 at = tall ? vec2(0.5, centre) : vec2(centre, 0.5);
		float side = (edges.y - edges.x + LEAN) * (tall ? size.y : size.x * stage);
		side = max(side, tall ? size.x : size.y);
		vec2 on_art = (place - at) * vec2(size.x * stage, size.y) / side * mix(0.97, 0.88, age) + 0.5;
		float inside = smoothstep(-0.0015, 0.0015, along - edges.x) * smoothstep(-0.0015, 0.0015, edges.y - along) * pane;
		float glint = exp(-pow((along - mix(-0.4, 1.5, age * 1.6)) * 14.0, 2.0));
		color = mix(color, art(on_art) * 1.06 + glint * 0.35, inside);
		shade = max(shade, inside);
		float rim = min(abs(along - edges.x), abs(along - edges.y));
		color += mix(tint.rgb, vec3(1.0), 0.75) * (smoothstep(0.0042, 0.0022, rim) + 0.45 * exp(-rim * 60.0)) * pane;
	}
	// The scene sinks into the night toward the title, without an edge.
	float beside = tall ? smoothstep(0.52, 0.86, UV.y) : smoothstep(0.62, 0.08, mix(place.x, 1.0 - place.x, mirrored)) * smoothstep(-0.1, 0.75, UV.y);
	beside *= smoothstep(1.4, 0.6, abs(place.x - 0.5)); // far outside the stage the storm goes on
	color = mix(color, NIGHT, beside * TITLE_SHADE);
	shade = max(shade, beside * TITLE_SHADE);
	// Fully open it covers the table, which then need not be drawn (monster_reveal.gd).
	COLOR = vec4(color, mix(shade, 1.0, open) * open);
}
