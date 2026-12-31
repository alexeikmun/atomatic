shader_type spatial;
// A shiny ball with the symbol of its particle on the side that faces the camera.

#include "res://scenes/particles/particle_front.gdshaderinc"

uniform vec3 ball_color : source_color;
uniform vec3 ink_color : source_color = vec3(0.08, 0.07, 0.15);
uniform sampler2D symbol : hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float glow = 0.45;

varying flat vec3 front;

void vertex() {
	front = -normalize(MODELVIEW_MATRIX[3].xyz);
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	float ink = letter(symbol, place_around(normal, front));
	vec3 color = mix(round_color(ball_color, normal, front), ink_color * 0.5, ink);
	ALBEDO = color;
	EMISSION = color * glow * (1.0 - ink) + vec3(0.75) * shine(normal, front);
	ROUGHNESS = 0.35;
	SPECULAR = 0.15;
}
