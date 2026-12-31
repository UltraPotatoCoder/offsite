shader_type spatial;
// The same pieces as the marks, drawn from above into a small picture. The grass reads it to
// lie down where a wheel went.
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never;

uniform int pieces = 1;
uniform int oldest = 0;

const float WIDTH = 0.75;

varying flat float strength;
varying float across;

void vertex() {
	float size = length(MODEL_MATRIX[2].xyz);
	strength = smoothstep(0.0, 0.12, float((INSTANCE_ID - oldest + pieces) % pieces) / float(pieces));
	across = VERTEX.x * 2.0;
	VERTEX.x *= WIDTH / max(length(MODEL_MATRIX[0].xyz), 0.001);
	VERTEX.z *= 1.0 + 0.3 / max(size, 0.02);
	if (size < 0.02) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = strength * smoothstep(1.0, 0.55, abs(across));
}
