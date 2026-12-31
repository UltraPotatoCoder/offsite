shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, skip_vertex_transform;

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// How far the grass goes, in metres.
uniform float reach = 60.0;
#include "res://modules/art/wind.gdshaderinc"

varying float up;
varying vec3 tint;

void vertex() {
	up = 1.0 - UV.y;
	float cell = INSTANCE_CUSTOM.x;
	UV = (vec2(mod(cell, 4.0), floor(cell / 4.0)) + mix(vec2(0.01), vec2(0.99), UV)) / 4.0;
	tint = COLOR.rgb * mix(vec3(0.86, 0.90, 0.84), vec3(1.10, 1.06, 0.92), INSTANCE_CUSTOM.y);
	// Grows out of the ground at the far edge. Each clump has its own limit, so no line
	// moves over the ground.
	vec3 foot = MODEL_MATRIX[3].xyz;
	float far = distance(CAMERA_POSITION_WORLD, foot) / reach;
	float limit = INSTANCE_CUSTOM.z;
	float grown = 1.0 - smoothstep(limit - 0.25, limit, far);
	vec3 place = foot + (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz * grown;
	float quick = sin(TIME * 2.6 + place.x * 1.3 + place.z * 0.9);
	vec3 push = (wind_push(place.xz, TIME) * 0.17 + vec3(0.05 * quick, 0.0, 0.03 * quick)) * up * up * grown;
	push.y -= 0.35 * length(push.xz);
	VERTEX = (VIEW_MATRIX * vec4(place + push, 1.0)).xyz;
	// Lit like the ground it stands on, so grass and ground read as one.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	vec4 leaf = texture(leaves, UV);
	vec2 texels = UV * vec2(textureSize(leaves, 0));
	float level = 0.5 * log2(max(dot(dFdx(texels), dFdx(texels)), dot(dFdy(texels), dFdy(texels))));
	ALPHA = leaf.a * (1.0 + max(level, 0.0) * 0.25);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALBEDO = leaf.rgb * tint * mix(0.72, 1.08, up);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.26, 0.32, 0.08) * up;
}
