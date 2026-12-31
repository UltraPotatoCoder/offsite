shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// The sea and the rivers. UV is in metres along (y) and across (x) the current.

uniform sampler2D depth_picture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripples : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.27, 0.49, 0.45);
uniform vec3 deep : source_color = vec3(0.05, 0.17, 0.23);
uniform vec3 foam : source_color = vec3(0.86, 0.92, 0.90);
uniform float clear_metres = 3.5;
uniform float speed = 0.9;
uniform bool river = false;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 slope(vec2 uv) { return texture(ripples, uv).rg - 0.5; }

void fragment() {
	float seen = texture(depth_picture, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, seen, 1.0);
	float through = max(VERTEX.z - behind.z / behind.w, 0.0);
	float far = length(VERTEX);
	// Depth straight down, about, so it does not change with the angle you look from.
	vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float depth = through * mix(abs(look.y), 1.0, 0.25);

	vec2 uv = river ? UV : place.xz;
	vec2 flow = river ? vec2(0.0, -TIME * speed) : vec2(TIME * 0.35, TIME * 0.2);
	float calm = 1.0 / (1.0 + far * 0.012);
	vec2 wave = slope((uv + flow) / 11.0) + 0.7 * slope((uv * vec2(1.0, 0.8) + flow * 1.35) / 4.3 + 0.37);
	wave += 0.6 * slope((uv + flow * 0.6) / 47.0);
	wave *= mix(0.25, 1.0, calm) * 0.42;
	vec3 up = normalize(vec3(wave.x, 1.0, wave.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? up : -up, 0.0)).xyz);

	float murk = 1.0 - exp(-depth / clear_metres);
	vec3 colour = mix(shallow, deep, smoothstep(0.0, 1.0, murk));
	// Painted foam: a line at the shore and streaks along the current.
	float speckle = texture(ripples, (uv + flow * 1.1) / 7.0).b;
	float edge = smoothstep(0.20, 0.05, depth + (speckle - 0.5) * 0.35) * mix(0.35, 1.0, calm);
	float streaks = river ? smoothstep(0.66, 0.74, texture(ripples, (uv * vec2(1.0, 0.16) + flow * vec2(1.0, 0.25)) / 9.0).b) * 0.45 : 0.0;
	float white = max(edge * 0.6, streaks * calm);
	ALBEDO = mix(colour, foam, white);
	ROUGHNESS = mix(0.08, 0.35, clamp(far / 1500.0, 0.0, 1.0));
	SPECULAR = 0.55;
	ALPHA = clamp(max(smoothstep(0.0, 0.25, depth) * mix(0.55, 0.985, murk), white), 0.0, 1.0);
}
