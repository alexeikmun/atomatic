shader_type spatial;
// The balls inside a composed particle, turning around each other. Their colors
// are in the mesh.

#include "res://scenes/particles/particle_front.gdshaderinc"

uniform float turns_per_second = 0.22;
uniform float glow = 0.45;
varying vec3 ball_color;
varying flat vec3 front;

void vertex() {
	float angle = TIME * turns_per_second * TAU;
	mat3 turn = mat3(vec3(cos(angle), 0.0, -sin(angle)), vec3(0.0, 1.0, 0.0),
			vec3(sin(angle), 0.0, cos(angle)));
	VERTEX = turn * VERTEX;
	NORMAL = turn * NORMAL;
	front = -normalize(MODELVIEW_MATRIX[3].xyz);
	ball_color = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	vec3 color = round_color(ball_color, normal, front);
	ALBEDO = color;
	EMISSION = color * glow + vec3(0.6) * shine(normal, front);
	ROUGHNESS = 0.35;
	SPECULAR = 0.15;
}
