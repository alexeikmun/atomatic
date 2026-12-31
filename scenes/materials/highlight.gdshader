shader_type spatial;
// Second pass of the outline: a larger copy, drawn only outside the mark, so
// it never covers lamps, gauges or anything else on the machine.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

uniform vec3 color : source_color = vec3(1.0, 0.93, 0.7);
uniform float brightness = 1.6;
uniform float thickness = 0.06;
uniform vec3 fill_color : source_color = vec3(0.3, 0.9, 0.65);
// Height in the world, in meters. Below it, the outline has the fill color.
uniform float fill_height = -1000.0;

varying float height;

void vertex() {
	// Grow sideways and up by the same amount. Following the normals instead
	// would open gaps at hard edges.
	vec2 sideways = VERTEX.xz / max(length(VERTEX.xz), 0.001);
	float up = clamp(VERTEX.y * 20.0, -1.0, 1.0);
	VERTEX += vec3(sideways.x, up, sideways.y) * thickness;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	ALBEDO = (height < fill_height ? fill_color : color) * brightness;
	ALPHA = 1.0;
}
