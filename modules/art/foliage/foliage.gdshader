shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// Leaf cards. The normals in the model point away from the middle of the crown.

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint_a : source_color = vec3(1.0);
uniform vec3 tint_b : source_color = vec3(1.0);
uniform float sway = 0.12; // metres at the top of a tree
uniform float flutter = 0.03;
uniform float snow : hint_range(0.0, 1.0) = 0.0;
uniform vec3 through : source_color = vec3(0.30, 0.36, 0.10); // light shining through
#include "res://modules/art/draw_range.gdshaderinc"
#include "res://modules/art/wind.gdshaderinc"

varying vec3 tint;
varying float up_way;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float pick = fract(sin(dot(floor(origin.xz * 4.0), vec2(39.346, 11.135))) * 24634.6345);
	tint = mix(tint_a, tint_b, pick);
	VERTEX *= grown_size(origin, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height = max(place.y - origin.y, 0.0);
	vec3 push = wind_push(origin.xz, TIME) * sway * pow(height / 8.0, 1.5);
	push += flutter * vec3(sin(TIME * 2.3 + place.x * 1.7 + place.y), 0.6 * sin(TIME * 1.9 + place.z * 1.3), cos(TIME * 2.1 + place.z * 1.9)) * min(height, 1.0);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * push;
	up_way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
	if (out_of_range(origin, MAIN_CAM_INV_VIEW_MATRIX[3].xyz)) VERTEX = vec3(0.0 / 0.0);
}

void fragment() {
	vec4 leaf = texture(leaves, UV);
	// Small copies of the picture fade out, so far leaves need a lower limit.
	vec2 texels = UV * vec2(textureSize(leaves, 0));
	float level = 0.5 * log2(max(dot(dFdx(texels), dFdx(texels)), dot(dFdy(texels), dFdy(texels))));
	ALPHA = leaf.a * (1.0 + max(level, 0.0) * 0.25);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 colour = leaf.rgb * tint * COLOR.rgb;
	colour = mix(colour, vec3(0.88, 0.93, 0.98), snow * smoothstep(0.25, 0.75, up_way + 0.5 * (leaf.g - 0.3)));
	ALBEDO = colour;
	// Both sides of a card use the crown's normal.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	BACKLIGHT = through * COLOR.rgb * (1.0 - snow);
}
