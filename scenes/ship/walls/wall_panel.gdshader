shader_type spatial;
// A molded wall panel. Panels with a window have a round hole, whose edge is
// always behind the window's frame.

#include "wall_flicker.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.30, 0.285, 0.375);
uniform vec3 light_color : source_color = vec3(0.35, 0.90, 1.00);
uniform float variation : hint_range(0.0, 0.3) = 0.07;
// From the middle of the panel.
uniform vec2 hole_middle = vec2(0.0, 0.15);
uniform float hole_radius = 0.71;
uniform float light_height = 1.23;

varying vec3 place;
varying flat vec3 data;

void vertex() {
	place = VERTEX;
	data = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	bool has_window = data.x > 0.5;
	if (has_window && length(place.xy - hole_middle) < hole_radius) {
		discard;
	}
	ALBEDO = base_color * (1.0 + (data.y - 0.5) * 2.0 * variation);
	ROUGHNESS = 0.5;
	SPECULAR = 0.4;
	// Keeps the walls that face away from the light from turning blue.
	EMISSION = base_color * 0.05;
	if (has_window && place.z > 0.0) {
		vec2 from_light = vec2(max(abs(place.x) - 0.45, 0.0), place.y - light_height);
		float strength = data.z > 0.5 ? wall_flicker(TIME) : 1.0;
		EMISSION += light_color * 0.07 * strength * exp(-length(from_light) / 0.22);
	}
}
