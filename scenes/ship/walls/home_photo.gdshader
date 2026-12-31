shader_type spatial;
// The alien's home planet: green like the alien, with a ring and two moons.
// Edges are as soft as a pixel, so nothing flickers from far away.

varying vec2 at;

float fill(float d) {
	return clamp(0.5 - d / max(fwidth(d), 0.0005), 0.0, 1.0);
}

void vertex() {
	at = UV * 2.0 - 1.0;
}

void fragment() {
	vec2 p = vec2(at.x * 1.25, at.y);
	vec3 color = mix(vec3(0.16, 0.13, 0.33), vec3(0.42, 0.27, 0.50), at.y * 0.5 + 0.5);
	color = mix(color, vec3(0.95, 0.90, 0.80), fill(length(p - vec2(-0.85, -0.55)) - 0.05));
	color = mix(color, vec3(0.95, 0.90, 0.80), fill(length(p - vec2(0.55, -0.72)) - 0.04));
	color = mix(color, vec3(0.95, 0.90, 0.80), fill(length(p - vec2(-0.70, 0.62)) - 0.04));
	color = mix(color, vec3(0.86, 0.66, 0.62), fill(length(p - vec2(0.86, -0.30)) - 0.14));

	vec2 q = vec2(0.94 * p.x + 0.34 * p.y, 0.94 * p.y - 0.34 * p.x);
	float ring = abs(length(q * vec2(1.0, 3.6)) - 0.90) - 0.09;
	float planet = length(p) - 0.56;
	vec3 land = mix(vec3(0.42, 0.68, 0.34), vec3(0.24, 0.46, 0.36),
			smoothstep(-0.3, 0.6, dot(p, vec2(0.7, 0.7))));
	land = mix(land, vec3(0.62, 0.80, 0.46), fill(length((p - vec2(-0.18, -0.20)) * vec2(1.0, 1.5)) - 0.20));
	land = mix(land, vec3(0.62, 0.80, 0.46), fill(length((p - vec2(0.18, 0.16)) * vec2(1.0, 1.7)) - 0.17));
	vec3 band = vec3(0.90, 0.80, 0.58);
	// The far half of the ring is behind the planet.
	color = mix(color, band, fill(ring) * step(q.y, 0.0));
	color = mix(color, land, fill(planet));
	color = mix(color, band, fill(ring) * step(0.0, q.y));
	ALBEDO = color * 0.72;
	ROUGHNESS = 0.6;
}
