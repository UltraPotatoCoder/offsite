shader_type spatial;
// Tyre marks. Each piece is a box around the ground that finds the ground inside it from the
// depth picture, so the mark follows every stone and ripple. It multiplies what is there.
render_mode blend_mul, depth_draw_never, depth_test_disabled, cull_front, specular_disabled, ambient_light_disabled, fog_disabled;

uniform sampler2D depth_picture : hint_depth_texture, repeat_disable, filter_nearest;
/// How many pieces there are, and which one is replaced next. Old ones fade away.
uniform int pieces = 1;
uniform int oldest = 0;
uniform float reach = 200.0;

/// How far above and below the wheel the box looks for ground, in metres. The ground only
/// has real depth near the camera, so further away the box can be flatter.
const vec2 HALF_HEIGHT = vec2(0.32, 0.12);
/// The soft edges need room next to the tyre itself.
const float ROOM = 2.2;

varying flat vec3 middle;
varying flat vec3 side;
varying flat vec3 up;
varying flat vec3 along;
/// Length and width of the piece in metres, then how strong it is.
varying flat vec3 size;
/// Corner at the start, corner at the end, metres rolled before this piece, depth.
varying flat vec4 piece;
varying flat vec3 tint;
varying flat float half_height;
varying vec3 slope;

void vertex() {
	mat4 to_view = VIEW_MATRIX * MODEL_MATRIX;
	middle = to_view[3].xyz;
	size = vec3(length(MODEL_MATRIX[2].xyz), length(MODEL_MATRIX[0].xyz), 0.0);
	float age = float((INSTANCE_ID - oldest + pieces) % pieces) / float(pieces);
	size.z = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(reach * 0.6, reach, length(middle)));
	half_height = mix(HALF_HEIGHT.x, HALF_HEIGHT.y, smoothstep(20.0, 60.0, length(middle)));
	piece = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
	if (size.x < 0.001 || size.z <= 0.0) {
		VERTEX = vec3(0.0);
	} else {
		side = normalize(to_view[0].xyz);
		up = normalize(to_view[1].xyz);
		along = normalize(to_view[2].xyz);
		VERTEX *= vec3(ROOM, half_height * 2.0, 1.0 + size.y * ROOM / size.x);
	}
}

void fragment() {
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_picture, SCREEN_UV).r, 1.0);
	vec3 ground = seen.xyz / seen.w;
	vec3 from_middle = ground - middle;
	float across = dot(from_middle, side);
	float forward = dot(from_middle, along);
	float height = dot(from_middle, up);
	float pixel = length(ground) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	if (abs(height) > half_height || forward + size.x * 0.5 < -across * piece.x || forward - size.x * 0.5 > across * piece.y) {
		discard;
	}
	// From far away the tyre is thinner than a pixel. Draw it wider and fainter there.
	float half_width = size.y * 0.5;
	float drawn = max(half_width, pixel * 0.75);
	float out_from_middle = abs(across) / drawn;
	float inside = 1.0 - smoothstep(0.75, 1.0 + min(pixel / drawn, 0.6), out_from_middle);
	float strength = size.z * half_width / drawn * smoothstep(half_height, half_height * 0.6, abs(height));

	// The tread: blocks in rows that lean outwards.
	float row = (piece.z + forward + size.x * 0.5) / 0.085 + out_from_middle * 0.7;
	float close = smoothstep(0.02, 0.006, pixel);
	float block = smoothstep(0.18, 0.34, abs(fract(row) - 0.5)) * smoothstep(0.10, 0.24, out_from_middle);
	float pressed = mix(0.65, mix(0.4, 1.0, block), close);

	EMISSION = mix(vec3(1.0), mix(vec3(1.0), tint, pressed / 0.65), inside * strength);
	ALBEDO = vec3(1.0);

	// The sides of the groove catch the light or turn away from it, and so do the edges of
	// what the tyre pushed out.
	float wall = smoothstep(0.62, 0.86, out_from_middle) * (1.0 - smoothstep(0.98, 1.2, out_from_middle));
	float bank = smoothstep(1.15, 1.45, out_from_middle) * (1.0 - smoothstep(1.6, 2.1, out_from_middle));
	float tilt = (bank * 0.5 - wall) * sign(across);
	float step_up = (smoothstep(0.1, 0.0, abs(fract(row) - 0.24)) - smoothstep(0.1, 0.0, abs(fract(row) - 0.76)));
	slope = (side * tilt + along * step_up * 0.35 * close * inside * smoothstep(0.10, 0.24, out_from_middle)) * piece.w * strength;
	NORMAL = up;
	LIGHT_VERTEX = ground;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float flat_light = max(dot(up, LIGHT), 0.0);
		DIFFUSE_LIGHT += vec3(clamp(0.7 * dot(slope, LIGHT) / (0.6 + flat_light), -0.35, 0.35)) * ATTENUATION;
	}
}
