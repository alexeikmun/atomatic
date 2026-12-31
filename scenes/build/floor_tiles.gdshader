shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// One floor cell. INSTANCE_CUSTOM.x holds its FloorTiles.Kind. Every kind has
// its own drawing, so color is never the only cue.

uniform vec3 line_color : source_color = vec3(0.62, 0.55, 1.0);
uniform vec3 good_color : source_color = vec3(0.45, 1.0, 0.75);
uniform vec3 bad_color : source_color = vec3(1.0, 0.36, 0.25);

varying flat float kind;
varying vec3 world;

void vertex() {
	kind = INSTANCE_CUSTOM.x;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float cover(float distance_to_edge) {
	return clamp(0.5 - distance_to_edge / max(fwidth(distance_to_edge), 0.0001), 0.0, 1.0);
}

float rounded_box(vec2 p, float half_size, float radius) {
	vec2 q = abs(p) - half_size + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 along = b - a;
	return length(p - a - along * clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0));
}

void fragment() {
	vec2 p = UV - 0.5;
	float box = rounded_box(p, 0.47, 0.1);
	float inside = cover(box);
	float stripes = cover(abs(fract((world.x + world.z) * 2.5) - 0.5) - 0.16);
	vec3 color = line_color;
	float alpha = inside * (1.0 - cover(box + 0.018)) * 0.45;
	if (kind > 3.5) {
		// Bad: stripes and a cross.
		color = bad_color;
		float cross_mark = cover(min(segment(p, vec2(-0.17), vec2(0.17)),
				segment(p, vec2(-0.17, 0.17), vec2(0.17, -0.17))) - 0.05);
		float edge = inside * (1.0 - cover(box + 0.045));
		alpha = max(max(edge, cross_mark), inside * (0.22 + 0.3 * stripes));
	} else if (kind > 2.5) {
		// Where the alien will use it: a ring.
		color = good_color;
		alpha = max(alpha, cover(abs(length(p) - 0.2) - 0.045) * 0.9);
	} else if (kind > 1.5) {
		// Good: a plain fill with a strong edge.
		color = good_color;
		alpha = max(inside * (1.0 - cover(box + 0.045)), inside * 0.3);
	} else if (kind > 0.5) {
		// Taken by another machine: faint stripes.
		alpha = max(alpha, inside * stripes * 0.4);
	}
	ALBEDO = color;
	ALPHA = alpha;
}
