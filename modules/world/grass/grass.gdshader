shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, skip_vertex_transform;

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://modules/art/wind.gdshaderinc"

// The average colour of each ground texture, in the order of build_textures.gd.
uniform vec3 ground[12];
// Where wheels went, seen from above: the picture, then its middle and width in the world.
uniform sampler2D pressed : hint_default_black, filter_linear, repeat_disable;
uniform vec3 pressed_area = vec3(0.0, 0.0, 1.0);

varying float up;
varying vec3 tint;
varying vec4 under; // colour of the ground, and how much of it shows

void vertex() {
	up = 1.0 - UV.y;
	float cell = INSTANCE_CUSTOM.x;
	UV = (vec2(mod(cell, 4.0), floor(cell / 4.0)) + mix(vec2(0.01), vec2(0.99), UV)) / 4.0;
	tint = COLOR.rgb * mix(vec3(0.86, 0.90, 0.84), vec3(1.10, 1.06, 0.92), INSTANCE_CUSTOM.y);
	// Grows out of the ground when it comes into reach. Each clump has its own limit, so no
	// line moves over the ground.
	vec3 foot = MODEL_MATRIX[3].xyz;
	float far = distance(CAMERA_POSITION_WORLD, foot);
	float limit = INSTANCE_CUSTOM.z;
	float grown = 1.0 - smoothstep(limit * 0.7, limit, far);
	// Further out it takes on the colour of the ground, so you can't see it come up.
	under = vec4(ground[int(INSTANCE_CUSTOM.w + 0.5)] * COLOR.rgb, 0.6 * smoothstep(5.0, 90.0, far));
	vec3 place = foot + (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz * grown;
	vec2 on_picture = (foot.xz - pressed_area.xy) / pressed_area.z;
	float edge = max(abs(on_picture.x), abs(on_picture.y));
	float down = textureLod(pressed, on_picture + 0.5, 0.0).r * smoothstep(0.5, 0.4, edge);
	place.y = mix(place.y, foot.y + (place.y - foot.y) * 0.22, down);
	float quick = sin(TIME * 2.6 + place.x * 1.3 + place.z * 0.9);
	vec3 push = (wind_push(place.xz, TIME) * 0.17 + vec3(0.05 * quick, 0.0, 0.03 * quick)) * up * up * grown * (1.0 - down);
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
	ALBEDO = mix(leaf.rgb * tint * mix(0.72, 1.08, up), under.rgb, under.a);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.26, 0.32, 0.08) * up;
}
