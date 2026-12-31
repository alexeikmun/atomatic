shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled;
// Only a hint of a reflection: two soft stripes and a bright crescent at the
// edge. It adds light, so it never darkens what is outside.

uniform vec3 color : source_color = vec3(0.70, 0.88, 1.00);
uniform float strength : hint_range(0.0, 1.0) = 0.065;

varying vec3 to_camera;

void vertex() {
	to_camera = normalize((inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX);
}

float stripe(float at, float middle, float half_width) {
	return smoothstep(half_width, half_width * 0.6, abs(at - middle));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	// The stripes slide a little when the camera moves, like real ones.
	float at = (p.x - p.y) * 0.7071 + to_camera.x * 0.5;
	float stripes = stripe(at, -0.30, 0.13) + 0.6 * stripe(at, 0.02, 0.05);
	float edge = smoothstep(0.62, 0.96, r) * (0.35 + 0.65 * smoothstep(0.2, 1.2, dot(p, vec2(-0.7, -0.7))));
	ALBEDO = color;
	ALPHA = strength * (stripes * 0.75 + edge * 1.6) * step(r, 1.0);
}
