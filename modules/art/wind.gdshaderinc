// Slow gusts that travel over the land. Shared by trees, grass, ivy and cloth.
vec3 wind_push(vec2 place, float time) {
	float gust = 0.5 + 0.5 * sin(time * 0.55 - dot(place, vec2(0.021, 0.013)));
	float quick = sin(time * 1.7 - dot(place, vec2(0.11, 0.07)));
	return vec3(0.85, 0.0, 0.45) * (0.25 + 0.75 * gust + 0.25 * quick);
}
