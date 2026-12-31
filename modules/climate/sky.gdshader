shader_type sky;
render_mode use_debanding;
// A painted sky: soft bands of colour, a clear round sun, chunky clouds, stars at night.

uniform vec3 top : source_color = vec3(0.24, 0.47, 0.78);
uniform vec3 middle : source_color = vec3(0.50, 0.70, 0.90);
uniform vec3 horizon : source_color = vec3(0.78, 0.87, 0.92);
uniform vec3 glow : source_color = vec3(1.0, 0.75, 0.45);
uniform float glow_strength = 0.3;
uniform vec3 sun_way = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_disc : source_color = vec3(1.0, 0.96, 0.85);
uniform vec3 moon_way = vec3(0.0, -1.0, 0.0);
uniform vec3 cloud_light : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.68, 0.76, 0.86);
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.45;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float drift = 0.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

float clouds(vec2 uv) {
	float big = texture(noise, uv * 0.11 + vec2(drift, 0.3 * drift)).r;
	float small = texture(noise, uv * 0.41 + vec2(1.6 * drift, 0.0)).r;
	float tiny = texture(noise, uv * 1.3 + vec2(2.0 * drift, 0.5)).r;
	return big * 0.62 + small * 0.27 + tiny * 0.11;
}

void sky() {
	vec3 way = EYEDIR;
	float up = max(way.y, 0.0);
	vec3 colour = mix(horizon, middle, smoothstep(0.0, 0.22, up));
	colour = mix(colour, top, smoothstep(0.15, 0.85, up));
	float toward = max(dot(way, sun_way), 0.0);
	colour = mix(colour, glow, glow_strength * pow(toward, 5.0) * (1.0 - 0.7 * smoothstep(0.0, 0.6, up)));
	colour += glow * glow_strength * 0.35 * pow(toward, 60.0);

	if (night > 0.01) {
		vec3 cell = floor(way * 190.0);
		vec3 part = fract(way * 190.0) - 0.5;
		float pick = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float star = step(0.9965, pick) * smoothstep(0.35, 0.05, length(part)) * smoothstep(0.02, 0.25, way.y);
		colour += night * star * (0.5 + 0.8 * fract(pick * 7919.0));
		float moon = smoothstep(0.99955, 0.99965, dot(way, moon_way));
		colour = mix(colour, vec3(0.92, 0.94, 0.86) * (0.85 + 0.15 * texture(noise, way.xy * 6.0).r), moon * night);
		colour += night * vec3(0.20, 0.25, 0.32) * 0.35 * pow(max(dot(way, moon_way), 0.0), 40.0);
	}
	if (!AT_CUBEMAP_PASS) {
		float disc = smoothstep(0.99935, 0.99950, dot(way, sun_way));
		colour = mix(colour, sun_disc * 2.2, disc);
	}

	if (way.y > 0.015) {
		vec2 uv = way.xz / (way.y + 0.16);
		float here = clouds(uv);
		float limit = mix(0.70, 0.42, cloud_amount);
		// Two hard steps instead of a soft blend, like brush strokes.
		float body = smoothstep(limit, limit + 0.022, here);
		float lit = clouds(uv - normalize(sun_way.xz + vec2(0.001)) * 0.10);
		float shade = smoothstep(limit + 0.01, limit + 0.06, lit) * 0.55 + smoothstep(limit + 0.07, limit + 0.10, here) * 0.45;
		vec3 cloud = mix(cloud_light, cloud_shade, shade);
		cloud = mix(cloud, glow, glow_strength * 0.6 * pow(toward, 3.0));
		colour = mix(colour, cloud, body * smoothstep(0.015, 0.13, way.y) * 0.95);
	}
	COLOR = colour;
}
