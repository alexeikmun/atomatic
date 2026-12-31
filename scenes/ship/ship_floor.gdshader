shader_type spatial;
// Toy-like floor panels, each covering 2 x 2 build cells. Everything is drawn
// from distances, softened by how much floor a pixel covers, so thin lines fade
// instead of flickering when the camera moves.

const int VENT = 1;
const int HATCH = 2;
const int PATCH = 3;
const int CRACK = 4;

uniform vec3 base_color : source_color = vec3(0.245, 0.235, 0.30);
uniform vec3 patch_color : source_color = vec3(0.33, 0.28, 0.33);
uniform vec3 light_color : source_color = vec3(0.35, 0.90, 1.00);
uniform vec3 hull_color : source_color = vec3(0.17, 0.15, 0.27);
uniform float gap_darkness : hint_range(0.0, 1.0) = 0.45;
// How much the tiles differ from each other.
uniform float variation : hint_range(0.0, 0.3) = 0.09;
uniform float finish : hint_range(0.0, 1.0) = 0.48;

// Set by ship_floor.gd.
uniform ivec2 room_cells = ivec2(14, 9);
uniform float cell_size = 1.0;
// One pixel for each tile: its detail, its quarter turns and its shade.
uniform sampler2D tiles : filter_nearest, repeat_disable;

// In cells.
const float GAP = 0.017;
const float CORNER = 0.17;
const float BEVEL = 0.075;

varying vec3 place;
varying vec3 side;

struct Surface {
	vec3 color;
	vec2 slope;
	vec3 glow;
	float roughness;
};

void vertex() {
	place = VERTEX;
	side = NORMAL;
}

float rounded_box(vec2 p, vec2 half_size, float radius) {
	vec2 q = abs(p) - half_size + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 along = b - a;
	return length(p - a - along * clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0));
}

vec2 turned(vec2 p, float angle) {
	return vec2(cos(angle) * p.x + sin(angle) * p.y, cos(angle) * p.y - sin(angle) * p.x);
}

// How much of a pixel this wide lies inside a shape.
float fill(float d, float pixel) {
	return clamp(0.5 - d / pixel, 0.0, 1.0);
}

// The same for a line around d = 0. It gets fainter when it is thinner than a
// pixel.
float line(float d, float half_width, float pixel) {
	float from = max(d - pixel * 0.5, -half_width);
	float to = min(d + pixel * 0.5, half_width);
	return clamp((to - from) / pixel, 0.0, 1.0);
}

// The shapes of the details, as distances to their edge.
const int VENT_RIM = 0;
const int VENT_HOLE = 1;
const int VENT_SLATS = 2;
const int HATCH_LID = 3;
const int HATCH_HINGES = 4;
const int HATCH_HOLE = 5;
const int HATCH_HANDLE = 6;
const int PATCH_PLATE = 7;
const int PATCH_SCREWS = 8;
const int PATCH_SLOTS = 9;
const int CRACK_LINE = 10;

float shape(int id, vec2 p) {
	if (id == VENT_RIM) {
		return length(p) - 0.60;
	}
	if (id == VENT_HOLE) {
		return length(p) - 0.46;
	}
	if (id == VENT_SLATS) {
		float bar = abs(fract(p.y / 0.19 + 0.5) - 0.5) * 0.19 - 0.052;
		return max(bar, length(p) - 0.43);
	}
	if (id == HATCH_LID) {
		return rounded_box(p, vec2(0.64), 0.16);
	}
	if (id == HATCH_HINGES) {
		return segment(vec2(abs(p.x), p.y), vec2(0.24, -0.64), vec2(0.42, -0.64)) - 0.055;
	}
	if (id == HATCH_HOLE) {
		return segment(p, vec2(-0.17, 0.34), vec2(0.17, 0.34)) - 0.115;
	}
	if (id == HATCH_HANDLE) {
		return segment(p, vec2(-0.17, 0.34), vec2(0.17, 0.34)) - 0.045;
	}
	if (id == PATCH_PLATE) {
		return rounded_box(p, vec2(0.66, 0.52), 0.11);
	}
	vec2 from_screw = abs(p) - vec2(0.53, 0.39);
	if (id == PATCH_SCREWS) {
		return length(from_screw) - 0.075;
	}
	if (id == PATCH_SLOTS) {
		// Each screw is another kind, and one is missing.
		if (p.x < 0.0 && p.y < 0.0) {
			return min(segment(from_screw, vec2(-0.04), vec2(0.04)),
					segment(from_screw, vec2(-0.04, 0.04), vec2(0.04, -0.04))) - 0.015;
		}
		if (p.x < 0.0) {
			return segment(from_screw, vec2(-0.04, 0.02), vec2(0.04, -0.02)) - 0.017;
		}
		if (p.y < 0.0) {
			return max(abs(from_screw.x) * 0.866 + abs(from_screw.y) * 0.5, abs(from_screw.y)) - 0.034;
		}
		return length(from_screw) - 0.058;
	}
	float d = segment(p, vec2(-1.0, -0.42), vec2(-0.64, -0.26)) - 0.020;
	d = min(d, segment(p, vec2(-0.64, -0.26), vec2(-0.46, 0.08)) - 0.022);
	d = min(d, segment(p, vec2(-0.46, 0.08), vec2(-0.10, -0.04)) - 0.024);
	d = min(d, segment(p, vec2(-0.10, -0.04), vec2(0.13, 0.30)) - 0.020);
	d = min(d, segment(p, vec2(0.13, 0.30), vec2(0.40, 0.24)) - 0.015);
	d = min(d, segment(p, vec2(0.40, 0.24), vec2(0.56, 0.60)) - 0.009);
	d = min(d, segment(p, vec2(-0.10, -0.04), vec2(0.10, -0.38)) - 0.014);
	d = min(d, segment(p, vec2(0.10, -0.38), vec2(0.36, -0.48)) - 0.008);
	return min(d, segment(p, vec2(-0.46, 0.08), vec2(-0.56, 0.42)) - 0.009);
}

// The distance, the width of a pixel across the edge, and where outward is.
// Measured with steps instead of fwidth(), which breaks between two tiles.
vec4 measure(int id, vec2 p, vec2 right, vec2 down) {
	float d = shape(id, p);
	float pixel = length(vec2(shape(id, p + right) - d, shape(id, p + down) - d));
	const float STEP = 0.004;
	vec2 out_there = vec2(shape(id, p + vec2(STEP, 0.0)) - d, shape(id, p + vec2(0.0, STEP)) - d);
	return vec4(d, max(pixel, 0.0005), out_there / STEP);
}

// The slope of a rounded edge that goes down (or up, if negative) outward.
vec2 bevel(vec4 edge, float width, float height) {
	float t = clamp(-edge.x / width, 0.0, 1.0);
	float inside = fill(edge.x, edge.y);
	return edge.zw * (1.0 - t) * (1.0 - t) * height * inside * clamp(width / edge.y, 0.0, 1.0);
}

void add_vent(inout Surface s, vec2 p, vec2 right, vec2 down) {
	vec4 rim = measure(VENT_RIM, p, right, down);
	vec4 hole = measure(VENT_HOLE, p, right, down);
	vec4 slats = measure(VENT_SLATS, p, right, down);
	float on_rim = fill(rim.x, rim.y);
	float in_hole = fill(hole.x, hole.y);
	float on_slat = fill(slats.x, slats.y);
	s.color *= 1.0 - 0.45 * line(rim.x - 0.012, 0.014, rim.y);
	s.color = mix(s.color, base_color * 1.22, on_rim);
	s.color = mix(s.color, base_color * 0.22, in_hole);
	s.color = mix(s.color, base_color * 0.92, on_slat);
	s.slope = mix(s.slope, vec2(0.0), on_rim) + bevel(rim, 0.06, 0.7) + bevel(slats, 0.05, 0.6);
	s.roughness = mix(s.roughness, 0.9, in_hole * (1.0 - on_slat));
}

void add_hatch(inout Surface s, vec2 p, vec2 right, vec2 down) {
	vec4 lid = measure(HATCH_LID, p, right, down);
	vec4 hinges = measure(HATCH_HINGES, p, right, down);
	vec4 hole = measure(HATCH_HOLE, p, right, down);
	vec4 handle = measure(HATCH_HANDLE, p, right, down);
	float on_lid = fill(lid.x, lid.y);
	s.color = mix(s.color, base_color * 1.13, on_lid);
	s.color *= 1.0 - 0.6 * line(lid.x, 0.018, lid.y);
	s.slope = mix(s.slope, vec2(0.0), on_lid) + bevel(lid, 0.06, 0.6);
	s.color = mix(s.color, base_color * 0.35, fill(hole.x, hole.y));
	s.color = mix(s.color, base_color * 1.45, fill(handle.x, handle.y));
	s.color = mix(s.color, base_color * 1.4, fill(hinges.x, hinges.y));
	s.slope += bevel(handle, 0.04, 0.8) + bevel(hinges, 0.05, 0.8);
}

void add_patch(inout Surface s, vec2 p, vec2 right, vec2 down) {
	// Whoever put it here was in a hurry.
	const float ANGLE = 0.16;
	p = turned(p, ANGLE);
	right = turned(right, ANGLE);
	down = turned(down, ANGLE);
	vec4 plate = measure(PATCH_PLATE, p, right, down);
	vec4 screws = measure(PATCH_SCREWS, p, right, down);
	vec4 slots = measure(PATCH_SLOTS, p, right, down);
	float on_plate = fill(plate.x, plate.y);
	s.color *= 1.0 - 0.4 * (1.0 - smoothstep(0.0, 0.05, plate.x));
	s.color = mix(s.color, patch_color, on_plate);
	s.slope = mix(s.slope, vec2(0.0), on_plate) + turned(bevel(plate, 0.06, 0.8), -ANGLE);
	bool is_missing = p.x > 0.0 && p.y > 0.0;
	float tint = p.x < 0.0 ? (p.y < 0.0 ? 1.7 : 1.25) : 1.5;
	if (!is_missing) {
		s.color = mix(s.color, base_color * tint, fill(screws.x, screws.y));
		s.slope += turned(bevel(screws, 0.04, 0.7), -ANGLE);
	}
	s.color = mix(s.color, base_color * 0.3, fill(slots.x, slots.y));
}

// Mostly steady, with a short stutter now and then.
float flicker(float time) {
	float slow = 0.75 + 0.15 * sin(time * 1.7) + 0.10 * sin(time * 4.3 + 1.0);
	float stutter = smoothstep(0.93, 1.0, sin(time * 0.9)) * (0.5 + 0.5 * sin(time * 31.0));
	return slow * (1.0 - 0.6 * stutter);
}

void add_crack(inout Surface s, vec2 p, vec2 right, vec2 down, float time) {
	vec4 crack = measure(CRACK_LINE, p, right, down);
	float open = min(fill(crack.x, crack.y), clamp(0.04 / crack.y, 0.0, 1.0));
	s.color = mix(s.color, base_color * 0.25, open);
	s.slope -= crack.zw * 0.35 * (1.0 - smoothstep(0.0, 0.04, crack.x)) * (1.0 - open)
			* clamp(0.04 / crack.y, 0.0, 1.0);
	s.glow += light_color * flicker(time)
			* (0.22 * open + 0.035 * exp(-max(crack.x, 0.0) / 0.10));
}

void fragment() {
	vec2 at = place.xz / cell_size;
	vec2 right = dFdx(at);
	vec2 down = dFdy(at);
	vec2 room = vec2(room_cells);
	vec2 cells = at + room * 0.5;

	// In a room with an odd size, the last tiles are half as big. They are at
	// the back and at the right.
	vec2 shift = vec2(0.0, float(room_cells.y % 2));
	vec2 tile = floor((cells + shift) * 0.5);
	vec2 from = clamp(tile * 2.0 - shift, vec2(0.0), room);
	vec2 to = clamp(tile * 2.0 - shift + 2.0, vec2(0.0), room);
	vec2 half_size = (to - from) * 0.5;
	vec2 p = cells - (from + to) * 0.5;
	bool is_floor = side.y > 0.5 && min(half_size.x, half_size.y) > 0.1
			&& abs(at.x) <= room.x * 0.5 && abs(at.y) <= room.y * 0.5;

	Surface s;
	s.color = base_color * gap_darkness;
	s.slope = vec2(0.0);
	s.glow = vec3(0.0);
	s.roughness = 0.85;

	if (is_floor) {
		ivec3 data = ivec3(round(texelFetch(tiles, ivec2(tile), 0).rgb * 255.0));
		float shade = float(data.b) / 255.0 - 0.5;

		vec4 edge;
		edge.x = rounded_box(p, half_size - GAP, CORNER);
		vec2 q = abs(p) - (half_size - GAP - CORNER);
		vec2 out_there = q.x > 0.0 && q.y > 0.0 ? normalize(q)
				: (q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
		edge.zw = out_there * sign(p);
		edge.y = max(length(vec2(dot(edge.zw, right), dot(edge.zw, down))), 0.0005);

		Surface panel;
		panel.color = base_color * (1.0 + shade * 2.0 * variation)
				* mix(vec3(1.0), vec3(1.03, 1.0, 0.97), shade * 2.0);
		// The panels are very slightly domed, like molded plastic.
		panel.slope = p * 0.018 + bevel(edge, BEVEL, 0.75);
		panel.glow = vec3(0.0);
		panel.roughness = finish;

		// The build cells inside the tile.
		float reach = 1.0 - smoothstep(-0.16, -0.10, edge.x);
		float mark = 0.0;
		if (half_size.x > 0.75) {
			mark = line(p.x, 0.011, max(length(vec2(right.x, down.x)), 0.0005));
		}
		if (half_size.y > 0.75) {
			mark = max(mark, line(p.y, 0.011, max(length(vec2(right.y, down.y)), 0.0005)));
		}
		panel.color *= 1.0 - 0.26 * mark * reach;

		if (data.r != 0) {
			float angle = float(data.g) * PI * 0.5;
			vec2 own = turned(p, angle);
			vec2 own_right = turned(right, angle);
			vec2 own_down = turned(down, angle);
			vec2 kept = panel.slope;
			panel.slope = vec2(0.0);
			if (data.r == VENT) {
				add_vent(panel, own, own_right, own_down);
			} else if (data.r == HATCH) {
				add_hatch(panel, own, own_right, own_down);
			} else if (data.r == PATCH) {
				add_patch(panel, own, own_right, own_down);
			} else if (data.r == CRACK) {
				add_crack(panel, own, own_right, own_down, TIME);
			}
			panel.slope = kept + turned(panel.slope, -angle);
		}

		float covered = fill(edge.x, edge.y);
		s.color = mix(s.color, panel.color, covered);
		s.slope = panel.slope * covered;
		s.glow = panel.glow * covered;
		s.roughness = mix(s.roughness, panel.roughness, covered);

		// What the light strips along the walls throw on the floor.
		vec2 to_wall = (room * 0.5 - abs(at)) * cell_size;
		vec2 near = exp(-max(to_wall, vec2(0.0)) / 0.20);
		s.glow += light_color * 0.055 * (near.x + near.y) * mix(0.5, 1.0, covered);
	}

	ALBEDO = side.y > 0.5 ? s.color : hull_color;
	ROUGHNESS = s.roughness;
	SPECULAR = 0.45;
	METALLIC = 0.0;
	EMISSION = s.glow;
	if (is_floor) {
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX
				* vec4(normalize(vec3(s.slope.x, 1.0, s.slope.y)), 0.0)).xyz);
	}
}
