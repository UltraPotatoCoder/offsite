shader_type spatial;
// Tyre marks. Each piece is a box around the ground that finds the ground inside it from the
// depth picture, so the mark follows every stone and ripple. It multiplies what is there.
render_mode blend_mul, depth_draw_never, depth_test_disabled, cull_front, specular_disabled, ambient_light_disabled, fog_disabled;

uniform sampler2D depth_picture : hint_depth_texture, repeat_disable, filter_nearest;
/// How many pieces there are, and which one is replaced next. Old ones fade away.
uniform int pieces = 1;
uniform int oldest = 0;
uniform float reach = 200.0;

/// How far above and below the wheel the box looks for ground, in metres.
const float HALF_HEIGHT = 0.32;
/// The soft edges need room next to the tyre itself.
const float ROOM = 2.2;

varying flat vec3 middle;
varying flat vec3 side;
varying flat vec3 up;
varying flat vec3 along;
/// Length and width of the piece in metres, then how strong it is.
varying flat vec3 size;
/// Corner at the start, corner at the end, metres rolled before this piece.
varying flat vec3 piece;
/// What the front wheel left here, at the start and at the end: how far to the right its
/// track is, and how strong that is compared with this one.
varying flat vec2 apart;
varying flat vec2 under;
/// The look at both ends: what to multiply the ground with, and how deep the groove is.
varying flat vec4 look_from;
varying flat vec4 look_to;
varying vec3 slope;

vec3 unpack(float packed) {
	return floor(mod(vec3(packed / 65536.0, packed / 256.0, packed), 256.0)) / 255.0;
}

vec2 unpair(float packed) {
	return vec2(floor(packed / 4096.0), mod(packed, 4096.0)) / 1000.0;
}

struct Track {
	float inside;
	/// How hard the tread pressed here, around 1.
	float pressed;
	/// The slope sideways, and along the track.
	float tilt;
	float step_up;
};

/// What one wheel left at a place. [across] is 1 at the edge of the tyre.
Track track_at(float across, float rolled, float pixel) {
	Track track;
	float out_from_middle = abs(across);
	track.inside = 1.0 - smoothstep(0.75, 1.0 + min(pixel, 0.6), out_from_middle);
	// The tread: blocks in rows that lean outwards.
	float row = fract(rolled + out_from_middle * 0.7);
	float beside_middle = smoothstep(0.10, 0.24, out_from_middle);
	track.pressed = mix(0.6, 1.25, smoothstep(0.18, 0.34, abs(row - 0.5)) * beside_middle);
	float wall = smoothstep(0.62, 0.86, out_from_middle) * (1.0 - smoothstep(0.98, 1.2, out_from_middle));
	float bank = smoothstep(1.15, 1.45, out_from_middle) * (1.0 - smoothstep(1.6, 2.1, out_from_middle));
	track.tilt = (bank * 0.5 - wall) * sign(across);
	track.step_up = (smoothstep(0.1, 0.0, abs(row - 0.24)) - smoothstep(0.1, 0.0, abs(row - 0.76))) * beside_middle;
	return track;
}

void vertex() {
	mat4 to_view = VIEW_MATRIX * MODEL_MATRIX;
	middle = to_view[3].xyz;
	size = vec3(length(MODEL_MATRIX[2].xyz), length(MODEL_MATRIX[0].xyz), 0.0);
	float age = float((INSTANCE_ID - oldest + pieces) % pieces) / float(pieces);
	size.z = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(reach * 0.2, reach, length(middle)));
	piece = INSTANCE_CUSTOM.xyz;
	apart = unpair(INSTANCE_CUSTOM.w) - 1.0;
	under = unpair(COLOR.a);
	look_from = vec4(unpack(COLOR.r), unpair(COLOR.b).x);
	look_to = vec4(unpack(COLOR.g), unpair(COLOR.b).y);
	if (size.x < 0.001 || size.z <= 0.0) {
		VERTEX = vec3(0.0);
	} else {
		side = normalize(to_view[0].xyz);
		up = normalize(to_view[1].xyz);
		along = normalize(to_view[2].xyz);
		VERTEX *= vec3(ROOM, HALF_HEIGHT * 2.0, 1.0 + size.y * ROOM / size.x);
	}
}

void fragment() {
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_picture, SCREEN_UV).r, 1.0);
	vec3 ground = seen.xyz / seen.w;
	vec3 from_middle = ground - middle;
	float across = dot(from_middle, side);
	float forward = dot(from_middle, along);
	float height = dot(from_middle, up);
	// The size of a pixel there, in metres. The matrix is negative here, because y points down.
	float pixel = length(ground) * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	if (abs(height) > HALF_HEIGHT || forward + size.x * 0.5 < -across * piece.x || forward - size.x * 0.5 > across * piece.y) {
		discard;
	}
	// From far away the tyre is thinner than a pixel. Draw it wider and fainter there.
	float drawn = max(size.y * 0.5, pixel * 0.75);
	// Most of the box is empty.
	if (abs(across) > drawn * ROOM) {
		discard;
	}
	float part = clamp(forward / size.x + 0.5, 0.0, 1.0);
	vec4 look = mix(look_from, look_to, part);
	float strength = size.z * size.y * 0.5 / drawn * smoothstep(HALF_HEIGHT, HALF_HEIGHT * 0.6, abs(height));
	float close = smoothstep(0.02, 0.006, pixel);
	float rolled = (piece.z + forward + size.x * 0.5) / 0.085;

	// Where the front wheel already left its track, the rear wheel adds little. Without this
	// the ground would be twice as dark where the two tracks lie on top of each other.
	Track track = track_at(across / drawn, rolled, pixel / drawn);
	Track front = track_at((across - mix(apart.x, apart.y, part)) / drawn, rolled, pixel / drawn);
	float already = front.inside * mix(under.x, under.y, part);
	float adds = max(track.inside - already, 0.0) * mix(1.0, track.pressed, close) * strength;

	EMISSION = pow(look.rgb, vec3(adds));
	ALBEDO = vec3(1.0);
	// The sides of the groove catch the light or turn away from it, and so do the edges of
	// what the tyre pushed out. The rear wheel flattens the sides of the front wheel's groove.
	float has_front = min(already, 1.0);
	float tilt = track.tilt * (1.0 - has_front) - front.tilt * track.inside * step(0.001, under.x + under.y);
	slope = (side * tilt + along * track.step_up * 0.35 * close * track.inside * (1.0 - has_front)) * look.a * strength;
	NORMAL = up;
	LIGHT_VERTEX = ground;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float flat_light = max(dot(up, LIGHT), 0.0);
		DIFFUSE_LIGHT += vec3(clamp(0.7 * dot(slope, LIGHT) / (0.6 + flat_light), -0.35, 0.35)) * ATTENUATION;
	}
}
