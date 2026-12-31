shader_type particles;
render_mode disable_velocity, disable_force;
// Puts grass on the ground around the camera by reading the terrain's own maps on the
// graphics card. Based on the particle example that comes with Terrain3D (MIT licence).

#define MAX_REGIONS 1024

// Per ground texture: how thickly it grows, and which leaf pictures (from, count).
uniform float growth[12];
uniform vec2 pictures[12];
uniform float heights[12];

uniform uint rows = 1u;
uniform float gap = 0.5;
uniform float reach = 60.0;
uniform vec3 viewer = vec3(0.0);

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
	int layer = _region_map[cell.y * _region_map_size + cell.x] * inside - 1;
	return ivec3(ivec2(mod(uv, _region_size)), layer);
}

float height_at(vec2 cell) { return texelFetch(_height_maps, index_of(cell), 0).r; }

vec3 random(vec2 v) {
	vec3 p = fract(vec3(v.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

void start() {
	vec2 cell = vec2(float(uint(INDEX) % rows), float(uint(INDEX) / rows)) - float(rows >> 1u);
	vec2 spot = cell * gap + EMISSION_TRANSFORM[3].xz;
	vec3 r = random(spot * 4.0 + 5000.0);
	vec3 r2 = random(spot * 4.0 + 9000.0);
	spot += (r.xy - 0.5) * gap * 1.6;

	vec2 uv = spot * _vertex_density;
	vec2 base = floor(uv), f = fract(uv);
	ivec3 near = index_of(round(uv));
	float far = 0.0;
	bool gone = near.z < 0;
	float tall = 0.0;
	if (!gone) {
		float a = height_at(base), b = height_at(base + vec2(1.0, 0.0));
		float c = height_at(base + vec2(0.0, 1.0)), d = height_at(base + vec2(1.0, 1.0));
		float y = mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
		vec3 normal = normalize(vec3(a - b + c - d, 2.0 * _vertex_spacing, a - c + b - d));
		vec3 place = vec3(spot.x, y, spot.y);
		far = distance(viewer, place) / reach;

		uint control = floatBitsToUint(texelFetch(_control_maps, near, 0).r);
		int under = int(control >> 27u & 0x1Fu), over = int(control >> 22u & 0x1Fu);
		float blend = float(control >> 14u & 0xFFu) / 255.0;
		int id = clamp(r.z < blend ? over : under, 0, 11);
		vec4 tint = texelFetch(_color_maps, near, 0);

		// Clearings and thick patches.
		float patch = 0.5 + 0.25 * sin(spot.x * 0.21 + 1.3 * sin(spot.y * 0.13)) + 0.25 * sin(spot.y * 0.19 + 1.7 * sin(spot.x * 0.11));
		gone = r2.x > growth[id] * (0.45 + 0.75 * patch) || normal.y < 0.80 || far > 0.72 + 0.28 * r2.y * r2.x / max(growth[id], 0.1);
		tall = heights[id] * mix(0.65, 1.25, r2.y) * (0.75 + 0.45 * patch);
		tall *= 1.0 - 0.45 * smoothstep(0.55, 1.0, far);
		// Fewer but wider clumps further out look just as full.
		float wide = tall * mix(1.0, 1.35, smoothstep(0.2, 0.8, far));
		float turn = r.x * TAU;
		TRANSFORM[0].xyz = vec3(cos(turn), 0.0, sin(turn)) * wide;
		TRANSFORM[1].xyz = normalize(mix(vec3(0.0, 1.0, 0.0), normal, 0.5)) * tall;
		TRANSFORM[2].xyz = vec3(-sin(turn), 0.0, cos(turn)) * wide;
		TRANSFORM[3].xyz = place;
		COLOR = vec4(tint.rgb, 1.0);
		CUSTOM = vec4(pictures[id].x + floor(pow(r2.z, 6.0) * pictures[id].y * 0.999), r.z, 0.0, 0.0);
	}
	if (gone) {
		TRANSFORM[0].xyz = vec3(0.0);
		TRANSFORM[1].xyz = vec3(0.0);
		TRANSFORM[2].xyz = vec3(0.0);
		TRANSFORM[3].xyz = vec3(0.0, -10000.0, 0.0);
	}
}
