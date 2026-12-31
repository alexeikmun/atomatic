// The side of a ball that faces the camera, to print a letter on it, and the
// light on a small shiny ball. The front is the direction to the camera.

// From the middle of the front, as seen by the camera. The edge is at 1.
vec2 place_on_front(vec3 normal, vec3 front) {
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), front));
	return vec2(dot(normal, right), -dot(normal, cross(front, right)));
}

// The same, but wrapped around the ball.
vec2 place_around(vec3 normal, vec3 front) {
	vec2 side = place_on_front(normal, front);
	float angle = acos(clamp(dot(normal, front), -1.0, 1.0));
	return side / max(length(side), 0.001) * angle / (PI * 0.5);
}

float letter(sampler2D symbol, vec2 place) {
	vec2 uv = place * 0.5 + 0.5;
	return any(greaterThan(abs(place), vec2(1.0))) ? 0.0 : texture(symbol, uv).a;
}

// Darker below and toward the edge. Balls this small get little of the light of
// the room, and would look like flat discs without it.
vec3 round_color(vec3 color, vec3 normal, vec3 front) {
	vec2 place = place_on_front(normal, front);
	float light = clamp(dot(vec3(place, dot(normal, front)), normalize(vec3(-0.45, -0.7, 0.75))), 0.0, 1.0);
	return mix(color * color * 0.32, color * 1.12, smoothstep(0.0, 0.85, light));
}

// A small bright spot, always at the top left.
float shine(vec3 normal, vec3 front) {
	vec2 place = place_on_front(normal, front) - vec2(-0.36, -0.5);
	return 1.0 - smoothstep(0.07, 0.2, length(place * vec2(0.8, 1.15)));
}
