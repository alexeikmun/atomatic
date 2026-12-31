shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Draws a glove as a real 3D shape, for tools/build_cursors.gd. The model uses
// the units of the drawing, 64 on each side: x to the right, y down and z
// toward the viewer.

const int POINT = 0;
const int GRAB = 1;
const int OPEN = 2;

const int GLOVE = 0;
const int CUFF = 1;

const vec3 INK = vec3(0.10, 0.08, 0.20);
const vec3 GLOVE_COLOR = vec3(1.0, 0.955, 0.88);
const vec3 GLOVE_SHADE = vec3(0.66, 0.50, 0.66);
const vec3 CUFF_COLOR = vec3(0.70, 0.55, 0.97);
const vec3 CUFF_SHADE = vec3(0.33, 0.22, 0.62);

const float OUTLINE = 2.3;
const int SAMPLES = 4;

uniform int pose = 0;
// From the drawing to the model.
uniform mat3 to_model;
uniform vec2 middle = vec2(32.0);
uniform float zoom = 1.0;
// A red cross in the corner.
uniform bool has_badge = false;

float capsule(vec3 p, vec3 a, vec3 b, float r) {
	vec3 along = b - a;
	float t = clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0);
	return length(p - a - along * t) - r;
}

float ellipsoid(vec3 p, vec3 r) {
	float k = length(p / r);
	return k * (k - 1.0) / max(length(p / (r * r)), 0.0001);
}

float join(float a, float b, float softness) {
	float h = max(softness - abs(a - b), 0.0) / softness;
	return min(a, b) - h * h * softness * 0.25;
}

// A finger folded over the palm: up to the knuckle and back down.
float folded(vec3 p, float x, float top, float r) {
	return min(capsule(p, vec3(x, 40.0, 0.0), vec3(x, top, 3.0), r),
			capsule(p, vec3(x, top, 3.0), vec3(x, top + 8.5, 7.5), r));
}

float glove(vec3 p) {
	float palm = ellipsoid(p - vec3(32.5, 40.0, 0.0), vec3(16.0, 13.0, 8.5));
	float d;
	if (pose == POINT) {
		d = join(palm, capsule(p, vec3(25.0, 10.0, 0.0), vec3(25.5, 36.0, 0.0), 5.6), 4.0);
		d = join(d, folded(p, 35.4, 27.0, 4.9), 1.0);
		d = join(d, folded(p, 43.6, 30.0, 4.5), 1.0);
		d = join(d, capsule(p, vec3(21.0, 44.0, 2.0), vec3(12.0, 32.5, 4.0), 4.9), 3.0);
	} else if (pose == GRAB) {
		d = join(palm, folded(p, 23.0, 26.0, 5.2), 1.0);
		d = join(d, folded(p, 32.8, 24.0, 5.4), 1.0);
		d = join(d, folded(p, 42.4, 26.5, 5.0), 1.0);
		d = join(d, capsule(p, vec3(18.0, 46.0, 3.0), vec3(26.0, 42.5, 10.0), 4.7), 2.0);
	} else {
		d = join(palm, capsule(p, vec3(19.0, 14.0, 1.5), vec3(23.5, 36.0, 0.0), 5.0), 2.5);
		d = join(d, capsule(p, vec3(32.0, 9.5, 1.5), vec3(32.5, 36.0, 0.0), 5.2), 2.5);
		d = join(d, capsule(p, vec3(45.0, 14.0, 1.5), vec3(41.0, 36.0, 0.0), 4.9), 2.5);
		d = join(d, capsule(p, vec3(21.0, 45.0, 1.0), vec3(8.5, 32.5, 4.0), 4.9), 3.0);
	}
	return d;
}

// A puffy ring around the wrist.
float cuff(vec3 p) {
	p -= vec3(32.5, 54.0, 0.0);
	float ring = length(p.xz * vec2(1.0, 1.45)) - 10.5;
	return (length(vec2(max(ring, 0.0), p.y)) - 4.6) * 0.75;
}

float scene(vec3 p) {
	return min(glove(p), cuff(p));
}

vec3 normal_at(vec3 p) {
	vec2 e = vec2(0.05, 0.0);
	return normalize(vec3(
			scene(p + e.xyy) - scene(p - e.xyy),
			scene(p + e.yxy) - scene(p - e.yxy),
			scene(p + e.yyx) - scene(p - e.yyx)));
}

// How open the place is, from 0 in a fold to 1.
float openness(vec3 p, vec3 n) {
	float closed = 0.0;
	float weight = 1.0;
	for (int i = 1; i <= 5; i++) {
		float reach = float(i) * 1.1;
		closed += (reach - scene(p + n * reach)) * weight;
		weight *= 0.6;
	}
	return clamp(1.0 - closed * 0.22, 0.0, 1.0);
}

float light_reaching(vec3 p, vec3 to_light) {
	float lit = 1.0;
	float t = 0.6;
	for (int i = 0; i < 24; i++) {
		float d = scene(p + to_light * t);
		lit = min(lit, 5.0 * d / t);
		t += clamp(d, 0.3, 3.0);
	}
	return smoothstep(0.0, 1.0, clamp(lit, 0.0, 1.0));
}

vec3 shade(vec3 p, vec3 ray) {
	// The light stays at the upper left of the screen, however the hand turns.
	vec3 to_light = normalize(to_model * vec3(-0.55, -0.75, 0.75));
	vec3 n = normal_at(p);
	bool is_cuff = cuff(p) < glove(p);
	float lit = max(dot(n, to_light), 0.0) * mix(0.35, 1.0, light_reaching(p + n * 0.1, to_light));
	float open = openness(p, n);
	float amount = clamp((0.34 + 0.95 * lit) * mix(0.35, 1.0, open), 0.0, 1.0);
	vec3 color = is_cuff ? mix(CUFF_SHADE, CUFF_COLOR, amount)
			: mix(GLOVE_SHADE, GLOVE_COLOR, amount);
	float shine = pow(max(dot(n, normalize(to_light - ray)), 0.0), 38.0);
	color += vec3(shine * (is_cuff ? 0.45 : 0.3));
	// Light from behind at the lower right keeps the dark side round.
	float edge = pow(1.0 - max(dot(n, -ray), 0.0), 3.0);
	color += vec3(0.30, 0.24, 0.42) * edge * max(dot(n, to_model * vec3(0.7, 0.6, 0.0)), 0.0);
	return min(color, vec3(1.0));
}

vec4 badge(vec2 at) {
	vec2 p = at - vec2(50.0);
	float r = length(p);
	if (r > 11.8) {
		return vec4(0.0);
	}
	if (r > 9.4) {
		return vec4(INK, 1.0);
	}
	vec2 turned = abs(vec2(p.x + p.y, p.x - p.y) * 0.7071);
	if (min(turned.x, turned.y) < 1.7 && max(turned.x, turned.y) < 6.0) {
		return vec4(1.0);
	}
	float height = sqrt(1.0 - r * r / 100.0);
	float lit = clamp(dot(vec3(p / 10.0, height), normalize(vec3(-0.55, -0.75, 0.75))), 0.0, 1.0);
	return vec4(mix(vec3(0.66, 0.08, 0.24), vec3(1.0, 0.40, 0.44), lit), 1.0);
}

vec4 draw(vec2 at) {
	if (has_badge) {
		vec4 mark = badge(at);
		if (mark.a > 0.0) {
			return mark;
		}
	}
	vec3 ray = to_model * vec3(0.0, 0.0, -1.0);
	vec3 from = to_model * vec3((at - middle) / zoom, 40.0) + vec3(32.0, 32.0, 0.0);
	float t = 0.0;
	float nearest = 100.0;
	for (int i = 0; i < 110; i++) {
		float d = scene(from + ray * t);
		nearest = min(nearest, d);
		if (d < 0.01) {
			return vec4(shade(from + ray * t, ray), 1.0);
		}
		t += d * 0.8;
		if (t > 90.0) {
			break;
		}
	}
	return nearest * zoom < OUTLINE ? vec4(INK, 1.0) : vec4(0.0);
}

void fragment() {
	vec2 pixel = 64.0 * fwidth(UV);
	vec4 total = vec4(0.0);
	for (int y = 0; y < SAMPLES; y++) {
		for (int x = 0; x < SAMPLES; x++) {
			vec2 part = (vec2(float(x), float(y)) + 0.5) / float(SAMPLES) - 0.5;
			total += draw(UV * 64.0 + part * pixel);
		}
	}
	total /= float(SAMPLES * SAMPLES);
	COLOR = vec4(total.a > 0.0 ? total.rgb / total.a : INK, total.a);
}
