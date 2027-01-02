// The same as modules/art/draw_range.gdshaderinc, except that the small differences between
// plants depend on the place within a square. So they stay the same when everything moves
// back to the middle by whole squares.
uniform float show_from = 0.0;
uniform float show_until = 1000000.0;
uniform float grow_in = 0.0;

vec3 steady(vec3 origin) {
	return vec3(mod(origin.x, 2048.0), origin.y, mod(origin.z, 2048.0));
}

float uneven_distance(vec3 origin, vec3 camera) {
	float uneven = 0.92 + 0.16 * fract(sin(dot(floor(steady(origin).xz * 4.0), vec2(12.9898, 78.233))) * 43758.5453);
	return distance(origin, camera) * uneven;
}

bool out_of_range(vec3 origin, vec3 camera) {
	float far = uneven_distance(origin, camera);
	return far < show_from || far >= show_until;
}

float grown_size(vec3 origin, vec3 camera) {
	return clamp((show_until - uneven_distance(origin, camera)) / max(show_until * grow_in, 0.001), 0.0, 1.0);
}
