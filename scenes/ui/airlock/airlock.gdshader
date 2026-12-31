shader_type canvas_item;
// A round door that closes over the screen.

uniform float opening : hint_range(0.0, 1.0) = 1.0;
uniform vec4 door : source_color = vec4(0.1, 0.09, 0.2, 1.0);
uniform vec4 edge : source_color = vec4(0.8, 0.72, 1.0, 1.0);
uniform vec2 size = vec2(1280.0, 720.0);

void fragment() {
	float reach = length(size) * 0.5;
	float from_edge = length((UV - 0.5) * size) - opening * (reach + 24.0);
	float soft = fwidth(from_edge);
	COLOR = mix(edge, door, smoothstep(12.0 - soft, 12.0 + soft, from_edge));
	COLOR.a = smoothstep(-soft, soft, from_edge);
}
