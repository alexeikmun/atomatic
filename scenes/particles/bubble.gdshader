shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// The glass around a composed particle: clear in the middle, bright at the edge,
// with its symbol on a round badge.

#include "res://scenes/particles/particle_front.gdshaderinc"

uniform vec3 edge_color : source_color;
uniform vec3 ink_color : source_color = vec3(0.08, 0.07, 0.15);
uniform vec3 text_color : source_color = vec3(1.0, 0.965, 0.902);
uniform sampler2D symbol : hint_default_transparent, filter_linear_mipmap_anisotropic, repeat_disable;

const vec2 BADGE_PLACE = vec2(-0.45, 0.45);
const float BADGE_RADIUS = 0.37;

varying flat vec3 front;

void vertex() {
	front = -normalize(MODELVIEW_MATRIX[3].xyz);
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	float edge = pow(1.0 - clamp(dot(normal, front), 0.0, 1.0), 2.6);
	vec2 place = (place_on_front(normal, front) - BADGE_PLACE) / BADGE_RADIUS;
	float away = length(place);
	float soft = fwidth(away);
	float badge = 1.0 - smoothstep(1.0 - soft, 1.0, away);
	float inside = 1.0 - smoothstep(0.86 - soft, 0.86, away);
	float text = letter(symbol, place * 0.72 + vec2(0.0, 0.1)) * inside;
	vec3 badge_color = mix(mix(edge_color, ink_color, inside), text_color, text);
	ALBEDO = mix(edge_color, badge_color, badge);
	EMISSION = mix(edge_color * edge * 0.6, badge_color * 0.5, badge);
	ALPHA = mix(0.06 + 0.8 * edge, 1.0, badge);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6 * (1.0 - badge);
}
