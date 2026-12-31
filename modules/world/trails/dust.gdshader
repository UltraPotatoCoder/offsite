shader_type spatial;
// A puff of dust: a ball of air with more dust in the middle, and lumps in it. Each pixel
// adds up the dust between the camera and whatever is behind, so it wraps around the wheels
// and settles on the ground without hard edges. The sun lights it and trees shade it.
render_mode blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, skip_vertex_transform, specular_disabled;

uniform sampler2D depth_picture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler3D lumps : hint_default_white, repeat_enable, filter_linear;
uniform float now = 0.0;

const int STEPS = 6;
const float THICKNESS = 3.4;

varying flat vec3 middle;
varying flat float radius;
varying flat float amount;
varying flat vec3 seed;
varying vec3 inside;

// How much dust there is at a place in the ball, seen from its middle, where 1 is the edge.
float dust_at(vec3 place, vec3 offset, sampler3D noise) {
	float ball = max(1.0 - dot(place, place), 0.0);
	float lump = smoothstep(0.28, 0.72, texture(noise, place * 0.30 + offset).r);
	return smoothstep(0.0, 0.6, ball - (1.0 - lump) * 0.8);
}

void vertex() {
	// The instance transform holds numbers: the first push, then birth, seconds and size.
	vec3 push = MODEL_MATRIX[0].xyz;
	vec3 life = MODEL_MATRIX[1].xyz;
	float seconds = now - life.x;
	float age = seconds / max(life.y, 0.001);
	vec3 place = MODEL_MATRIX[3].xyz;
	// The air stops it quickly, and then the wind takes it.
	place += push * (1.0 - exp(-2.6 * seconds)) / 2.6;
	place += vec3(0.35, 0.10, 0.18) * seconds * age;
	radius = life.z * 0.5 * mix(0.35, 1.0, 1.0 - pow(1.0 - clamp(age, 0.0, 1.0), 2.5));
	middle = (VIEW_MATRIX * vec4(place + vec3(0.0, radius * 0.35, 0.0), 1.0)).xyz;
	amount = COLOR.a * smoothstep(0.0, 0.12, age) * pow(clamp(1.0 - age, 0.0, 1.0), 1.4);
	// Thin right in front of the camera, so it never hides the road.
	amount *= smoothstep(0.8, 3.0, -middle.z);
	seed = vec3(MODEL_MATRIX[2].x, MODEL_MATRIX[2].x * 7.3, seconds * 0.05);
	if (age < 0.0 || age >= 1.0 || amount < 0.004) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		// In front of the ball, and wide enough to cover it.
		float close = max(-middle.z - radius, 0.3);
		VERTEX = vec3(middle.xy * close / -middle.z + VERTEX.xy * 2.0 * radius * 1.15 * (close + 0.02) / max(-middle.z - radius * 0.5, 0.3), -close);
		POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	}
}

void fragment() {
	vec3 way = normalize(VERTEX);
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_picture, SCREEN_UV).r, 1.0);
	float solid = length(seen.xyz / seen.w);
	float nearest = dot(way, middle);
	float miss = dot(middle, middle) - nearest * nearest;
	float half_chord = sqrt(max(radius * radius - miss, 0.0));
	float from = max(nearest - half_chord, 0.0);
	float to = min(nearest + half_chord, solid);
	if (to <= from) {
		discard;
	}
	float stride = (to - from) / float(STEPS);
	float total = 0.0;
	vec3 average = vec3(0.0);
	for (int i = 0; i < STEPS; i++) {
		vec3 place = way * (from + stride * (float(i) + 0.5)) - middle;
		// In world directions, so that the lumps do not turn along with the camera.
		vec3 turned = (INV_VIEW_MATRIX * vec4(place, 0.0)).xyz / radius;
		float here = dust_at(turned, seed, lumps);
		total += here;
		average += place * here;
	}
	if (total <= 0.0) {
		discard;
	}
	average /= total;
	inside = average / radius;
	ALBEDO = COLOR.rgb;
	ALPHA = (1.0 - exp(-total * stride / radius * THICKNESS)) * amount;
	NORMAL = normalize(average - way * radius * 0.35);
	LIGHT_VERTEX = middle + average;
}

void light() {
	// Darker where there is more dust on the way to the light.
	vec3 towards = (INV_VIEW_MATRIX * vec4(inside + LIGHT * 0.45, 0.0)).xyz;
	float covered = dust_at(towards, seed, lumps);
	float facing = 0.5 + 0.5 * dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * mix(1.0, 0.6, covered) * mix(0.55, 1.1, facing);
}
