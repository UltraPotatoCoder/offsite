shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
// Far trees: one flat picture each, always turned to the camera.
// INSTANCE_CUSTOM.x is the number of the picture, .y its size in metres.

uniform sampler2D pictures : source_color, filter_linear_mipmap, repeat_disable;
uniform float grid = 4.0;
#include "res://modules/art/draw_range.gdshaderinc"

varying float shade;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 camera = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 away = camera - origin;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), away));
	vec3 up = vec3(0.0, 1.0, 0.0);
	float size = INSTANCE_CUSTOM.y * length(MODEL_MATRIX[1].xyz);
	float mirror = fract(origin.x * 3.7) > 0.5 ? 1.0 : -1.0;
	vec2 corner = UV;
	vec3 place = origin + right * (corner.x - 0.5) * mirror * size + up * (1.0 - corner.y) * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(place, 1.0)).xyz;
	float cell = INSTANCE_CUSTOM.x;
	UV = (vec2(mod(cell, grid), floor(cell / grid)) + mix(vec2(0.01), vec2(0.99), corner)) / grid;
	vec3 round_way = normalize(right * (corner.x - 0.5) * mirror * 1.6 + up * (0.9 - corner.y) + normalize(away) * 0.55);
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(round_way, 0.0)).xyz);
	shade = 0.86 + 0.28 * fract(sin(dot(floor(origin.xz * 4.0), vec2(39.346, 11.135))) * 24634.6345);
	if (out_of_range(origin, camera)) VERTEX = vec3(0.0 / 0.0);
}

void fragment() {
	vec4 picture = texture(pictures, UV);
	ALPHA = picture.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALBEDO = picture.rgb * shade;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	BACKLIGHT = picture.rgb * 0.35;
}
