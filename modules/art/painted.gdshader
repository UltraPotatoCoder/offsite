shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// For everything solid: rock, bark, concrete, metal. The colour comes from the model, and
// this adds brush marks, drips, cracks, and moss or snow on the upper sides.

uniform sampler2D brush : filter_linear_mipmap_anisotropic, repeat_enable; // tone, drips, moss, cracks
uniform float brush_size = 5.0; // metres before the marks repeat
uniform float tone_strength : hint_range(0.0, 1.0) = 0.45;
uniform float drip_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 drip_colour : source_color = vec3(0.30, 0.20, 0.13);
uniform float crack_strength : hint_range(0.0, 1.0) = 0.0;
uniform float moss : hint_range(0.0, 1.0) = 0.0;
uniform vec3 moss_dark : source_color = vec3(0.20, 0.32, 0.12);
uniform vec3 moss_light : source_color = vec3(0.45, 0.58, 0.22);
uniform float snow : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.9;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
#include "res://modules/art/draw_range.gdshaderinc"

varying vec3 spot;
varying vec3 side;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	// A different part of the marks for every copy.
	spot = VERTEX * scale + fract(MODEL_MATRIX[3].xyz * 0.137) * 31.0;
	side = NORMAL;
	VERTEX *= grown_size(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	if (out_of_range(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz)) VERTEX = vec3(0.0 / 0.0);
}

void fragment() {
	vec3 w = pow(abs(normalize(side)), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 p = spot / brush_size;
	p.y = -p.y;
	vec4 marks = texture(brush, p.zy) * w.x + texture(brush, p.xz) * w.y + texture(brush, p.xy) * w.z;
	vec3 up_way = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 colour = pow(COLOR.rgb, vec3(2.2)) * mix(1.0, 0.55 + marks.r * 0.95, tone_strength);
	colour = mix(colour, drip_colour * (0.7 + 0.6 * marks.r), drip_strength * smoothstep(0.42, 0.68, marks.g) * (1.0 - w.y));
	colour *= mix(1.0, marks.a, crack_strength * 0.6);
	float grown = moss * smoothstep(0.62, 0.78, marks.b + 0.27 * smoothstep(0.1, 0.9, up_way.y) + 0.35 * (moss - 0.5));
	colour = mix(colour, mix(moss_dark, moss_light, marks.r), grown);
	float white = snow * smoothstep(0.50, 0.62, up_way.y + 0.25 * (marks.b - 0.5));
	colour = mix(colour, vec3(0.90, 0.94, 0.98), white);
	ALBEDO = colour;
	ROUGHNESS = mix(roughness_value, 0.95, max(grown, white));
	METALLIC = metal * (1.0 - max(grown, white));
	SPECULAR = 0.35;
}
