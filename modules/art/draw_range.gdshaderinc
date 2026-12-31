// Hides one copy of a model outside a range of distances to the player's camera, so the
// detailed, simple and flat versions of a tree take turns. Each tree switches at a
// slightly different distance, so no line moves over the ground.
uniform float show_from = 0.0;
uniform float show_until = 1000000.0;
// The last part of that range in which it grows from nothing, from 0 to 1.
uniform float grow_in = 0.0;

bool out_of_range(vec3 origin, vec3 camera) {
	float uneven = 0.92 + 0.16 * fract(sin(dot(floor(origin.xz * 4.0), vec2(12.9898, 78.233))) * 43758.5453);
	float far = distance(origin, camera) * uneven;
	return far < show_from || far >= show_until;
}

// Small things have no flat version, so they grow out of the ground instead of popping up.
float grown_size(vec3 origin, vec3 camera) {
	float uneven = 0.92 + 0.16 * fract(sin(dot(floor(origin.xz * 4.0), vec2(12.9898, 78.233))) * 43758.5453);
	return clamp((show_until - distance(origin, camera) * uneven) / max(show_until * grow_in, 0.001), 0.0, 1.0);
}
