shader_type canvas_item;
// Light that flows through a toy tube.

uniform float line_length = 100.0;
// How much of the tube the light has reached.
uniform float fill : hint_range(0.0, 1.0) = 0.0;
// Where a bright pulse is, from 0 to 1. Outside of that it cannot be seen.
uniform float pulse = -1.0;
uniform vec4 deep : source_color;
uniform vec4 bright : source_color;

void fragment() {
	float along = UV.x * line_length;
	float flow = 0.5 + 0.5 * sin(along * 0.09 - TIME * 3.4);
	vec3 color = mix(deep.rgb, bright.rgb, flow);
	float gloss = smoothstep(0.2, 0.0, abs(UV.y - 0.3));
	color = mix(color, vec3(1.0), gloss * 0.45);
	float distance_to_pulse = (UV.x - pulse) * line_length / 26.0;
	color = mix(color, vec3(1.0), 0.95 * exp(-distance_to_pulse * distance_to_pulse));
	COLOR = vec4(color, step(UV.x, fill));
}
