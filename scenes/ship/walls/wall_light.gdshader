shader_type spatial;
render_mode unshaded, shadows_disabled;
// A soft light bar.

#include "wall_flicker.gdshaderinc"

uniform vec3 color : source_color = vec3(0.50, 0.88, 0.95);
uniform vec3 off_color : source_color = vec3(0.16, 0.28, 0.36);

varying flat float is_flickering;

void vertex() {
	is_flickering = INSTANCE_CUSTOM.x;
}

void fragment() {
	ALBEDO = mix(off_color, color, is_flickering > 0.5 ? wall_flicker(TIME) : 1.0);
}
