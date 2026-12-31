shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_mix;
// The soft dark area where a machine meets the floor. In meters, seen from
// above, with the front step toward +y.

uniform vec3 color : source_color = vec3(0.03, 0.02, 0.08);
uniform float strength : hint_range(0.0, 1.0) = 0.8;
uniform float softness = 0.24;
uniform float base_radius = 1.03;
uniform vec2 step_middle = vec2(0.0, 1.02);
uniform vec2 step_radius = vec2(0.46, 0.37);

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	float base = length(place) - base_radius;
	float front = (length((place - step_middle) / step_radius) - 1.0) * step_radius.y;
	// The step is lower, so it hides less light.
	float dark = max(exp(-max(base, 0.0) / softness), 0.7 * exp(-max(front, 0.0) / (softness * 0.6)));
	float edge = 1.0 - smoothstep(1.3, 1.7, length(place));
	ALBEDO = color;
	ALPHA = strength * dark * edge;
}
