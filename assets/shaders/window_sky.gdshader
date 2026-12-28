shader_type spatial;
render_mode unshaded;
// The evening sky behind a window: a warm edge, a deep blue top and stars.

uniform vec3 low : source_color = vec3(0.95, 0.42, 0.22);
uniform vec3 middle : source_color = vec3(0.32, 0.2, 0.48);
uniform vec3 high : source_color = vec3(0.03, 0.06, 0.2);
uniform float strength = 1.1;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float scatter(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 ray = normalize(place - CAMERA_POSITION_WORLD);
	float height = ray.y;
	vec3 sky = mix(low, middle, smoothstep(-0.25, 0.12, height));
	sky = mix(sky, high, smoothstep(0.05, 0.5, height));
	// Hills far away.
	float along = atan(ray.x, ray.z) * 6.0;
	float hills = -0.1 + 0.035 * sin(along) + 0.02 * sin(along * 2.7 + 1.0);
	sky = mix(vec3(0.05, 0.06, 0.14), sky, smoothstep(hills - 0.004, hills + 0.004, height));
	vec2 grid = vec2(along, height * 6.0) * 9.0;
	float star = scatter(floor(grid));
	float dot_shape = smoothstep(0.16, 0.0, length(fract(grid) - 0.5));
	sky += step(0.93, star) * dot_shape * smoothstep(0.02, 0.3, height);
	ALBEDO = sky * strength;
}
