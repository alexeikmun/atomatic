shader_type spatial;
// Last pass while a machine is held: covers it up to a height that rises, with
// a bright line at the top.
render_mode unshaded, depth_draw_never, shadows_disabled;

// The green of the machine while it is being placed.
uniform vec3 color : source_color = vec3(0.3, 0.9, 0.65);
uniform float strength : hint_range(0.0, 1.0) = 0.7;
uniform float line_width = 0.07;
// Height in the world, in meters.
uniform float fill_height = -1000.0;

varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (height > fill_height) {
		discard;
	}
	float line = smoothstep(fill_height - line_width, fill_height, height);
	ALBEDO = color * mix(1.0, 1.5, line);
	ALPHA = mix(strength, 1.0, line);
}
