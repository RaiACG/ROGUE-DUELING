// A monster's large picture on a very wide display (monster_reveal.gd): some still have their background, which melts into
// the storm at both sides instead of ending in an edge.
shader_type canvas_item;

const float MELT = 0.2;

void fragment() {
	COLOR.a *= smoothstep(0.5, 0.5 - MELT, abs(UV.x - 0.5));
}
