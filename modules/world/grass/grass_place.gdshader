shader_type particles;
render_mode disable_velocity, disable_force;
// Puts grass on one square of ground by reading the terrain's own maps on the graphics
// card. A clump depends only on its own whole-numbered place in the world, so it comes
// back exactly the same every time. Based on the particle example that comes with Terrain3D (MIT licence).

#define MAX_REGIONS 1024

// Per ground texture: how thickly it grows, and which leaf pictures (from, count).
uniform float growth[12];
uniform vec2 pictures[12];
uniform float heights[12];

uniform uint rows = 1u;
uniform float gap = 0.5; // metres between clumps of the first layer
uniform int layer = 0;
uniform int last_layer = 0;
uniform float reach = 60.0; // how far this layer goes, in metres
// Floors where nothing grows: the middle and the way along, and half the size.
uniform vec4 floors[16];
uniform vec2 floor_sizes[16];
uniform int floor_count = 0;

uniform float _vertex_density = 1.0;
uniform float _vertex_spacing = 1.0;
uniform float _region_size = 1024.0;
uniform float _region_texel_size = 0.0009765625;
uniform int _region_map_size = 32;
uniform int _region_map[1024];
uniform highp sampler2DArray _height_maps : repeat_disable;
uniform highp sampler2DArray _control_maps : repeat_disable;
uniform highp sampler2DArray _color_maps : repeat_disable;

ivec3 index_of(vec2 uv) {
	ivec2 cell = ivec2(floor(uv * _region_texel_size)) + (_region_map_size / 2);
	int inside = int(uint(cell.x | cell.y) < uint(_region_map_size));
	int slice = _region_map[cell.y * _region_map_size + cell.x] * inside - 1;
	return ivec3(ivec2(mod(uv, _region_size)), slice);
}

float height_at(vec2 cell) { return texelFetch(_height_maps, index_of(cell), 0).r; }

// Three random numbers for a clump. Whole numbers, because the smallest rounding in a
// position would give a different answer.
vec3 random(ivec2 id, uint kind) {
	uvec3 v = uvec3(uint(id.x + 65536), uint(id.y + 65536), kind) * 1664525u + 1013904223u;
	v.x += v.y * v.z;
	v.y += v.z * v.x;
	v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z;
	v.y += v.z * v.x;
	v.z += v.x * v.y;
	return vec3(v) / 4294967296.0;
}

// Of every four clumps in a layer, one belongs to the next layer, which goes twice as far.
// This finds it: from a place in layer "above" to the one in the layer below.
ivec2 chosen(ivec2 id, int above) {
	return id * 2 + ivec2(step(0.5, random(id, uint(above) + 10u).xy));
}

void start() {
	ivec2 id_here = ivec2(int(uint(INDEX) % rows), int(uint(INDEX) / rows)) - int(rows >> 1u);
	id_here += ivec2(round(EMISSION_TRANSFORM[3].xz / (gap * float(1 << layer))));
	bool taken = layer < last_layer && chosen(id_here >> 1, layer + 1) == id_here;
	for (int above = layer; above > 0; above--) id_here = chosen(id_here, above);
	vec3 r = random(id_here, 1u);
	vec3 r2 = random(id_here, 2u);
	vec2 spot = (vec2(id_here) + (r.xy - 0.5) * 1.6) * gap;

	vec2 uv = spot * _vertex_density;
	vec2 base = floor(uv), f = fract(uv);
	ivec3 near = index_of(round(uv));
	bool gone = taken || near.z < 0;
	for (int i = 0; i < floor_count; i++) {
		vec2 away = spot - floors[i].xy;
		vec2 along = floors[i].zw;
		vec2 inside = abs(vec2(dot(away, along), dot(away, vec2(-along.y, along.x))));
		gone = gone || (inside.x < floor_sizes[i].x && inside.y < floor_sizes[i].y);
	}
	float tall = 0.0;
	if (!gone) {
		float a = height_at(base), b = height_at(base + vec2(1.0, 0.0));
		float c = height_at(base + vec2(0.0, 1.0)), d = height_at(base + vec2(1.0, 1.0));
		float y = mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
		vec3 normal = normalize(vec3(a - b + c - d, 2.0 * _vertex_spacing, a - c + b - d));
		vec3 place = vec3(spot.x, y, spot.y);

		uint control = floatBitsToUint(texelFetch(_control_maps, near, 0).r);
		int under = int(control >> 27u & 0x1Fu), over = int(control >> 22u & 0x1Fu);
		float blend = float(control >> 14u & 0xFFu) / 255.0;
		int id = clamp(r.z < blend ? over : under, 0, 11);
		vec4 tint = texelFetch(_color_maps, near, 0);

		// Clearings and thick patches.
		float patch = 0.5 + 0.25 * sin(spot.x * 0.21 + 1.3 * sin(spot.y * 0.13)) + 0.25 * sin(spot.y * 0.19 + 1.7 * sin(spot.x * 0.11));
		gone = r2.x > growth[id] * (0.45 + 0.75 * patch) || normal.y < 0.80;
		tall = heights[id] * mix(0.65, 1.25, r2.y) * (0.75 + 0.45 * patch);
		float turn = r.x * TAU;
		TRANSFORM[0].xyz = vec3(cos(turn), 0.0, sin(turn)) * tall;
		TRANSFORM[1].xyz = normalize(mix(vec3(0.0, 1.0, 0.0), normal, 0.5)) * tall;
		TRANSFORM[2].xyz = vec3(-sin(turn), 0.0, cos(turn)) * tall;
		TRANSFORM[3].xyz = place;
		COLOR = vec4(tint.rgb, 1.0);
		CUSTOM = vec4(pictures[id].x + floor(pow(r2.z, 6.0) * pictures[id].y * 0.999), r.z,
				reach * mix(0.6, 1.0, random(id_here, 3u).x), float(id));
	}
	if (gone) {
		TRANSFORM[0].xyz = vec3(0.0);
		TRANSFORM[1].xyz = vec3(0.0);
		TRANSFORM[2].xyz = vec3(0.0);
		TRANSFORM[3].xyz = vec3(0.0, -10000.0, 0.0);
	}
}
