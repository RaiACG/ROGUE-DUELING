// A piece of the duel table that a blow broke out (tools/godot/rubble_art.py): polished marble above, rough stone where
// it broke, still hot from the blow. It tumbles through the air and comes to lie flat.
shader_type spatial;
render_mode shadows_disabled;

#include "res://shaders/noise.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float heat = 1.0;
uniform vec3 marble : source_color = vec3(0.21, 0.25, 0.44); // the polished side, as the table is

const float PIECES = 6.0; // in the mesh; every particle shows one of them
const vec3 STONE = vec3(0.075, 0.06, 0.13);
const vec3 WORN = vec3(0.78, 0.52, 0.2); // the gilded rim
const float TURNS = 16.0; // the farthest it tumbles, as an angle
const float LANDED = 0.6; // of its life

varying flat float shine; // of the side: 1 for the polished top
varying flat float rim;
varying vec3 spot;

mat3 turned(vec3 axis, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	vec3 o = axis * (1.0 - c);
	return mat3(o * axis.x + vec3(c, axis.z * s, -axis.y * s), o * axis.y + vec3(-axis.z * s, c, axis.x * s),
			o * axis.z + vec3(axis.y * s, -axis.x * s, c));
}

void vertex() {
	float own = float(INSTANCE_ID);
	vec3 chance = vec3(hash3(vec3(own, 1.0, 5.0)), hash3(vec3(own, 2.0, 7.0)), hash3(vec3(own, 3.0, 9.0)));
	shine = step(0.75, 1.0 - UV.y);
	rim = step(0.3, 1.0 - UV.y) - shine;
	float air = pow(1.0 - min(INSTANCE_CUSTOM.y / LANDED, 1.0), 1.5);
	mat3 tumble = turned(normalize(chance - 0.5 + vec3(0.001)), air * TURNS * (0.4 + chance.x));
	spot = VERTEX + chance * 9.0;
	VERTEX = tumble * VERTEX * step(abs(floor(UV.x * PIECES) - floor(chance.z * 0.999 * PIECES)), 0.5);
	NORMAL = tumble * NORMAL;
}

void fragment() {
	float grain = clouds(spot * 6.0);
	float broken = 1.0 - shine - rim;
	ALBEDO = marble * shine * (0.7 + grain) + WORN * rim + STONE * broken * (0.5 + grain);
	METALLIC = rim * 0.8;
	ROUGHNESS = mix(0.85, 0.18, shine + rim * 0.5);
	SPECULAR = 0.6;
	EMISSION = tint.rgb * heat * broken * (0.03 + 1.2 * smoothstep(0.62, 0.85, grain));
}
