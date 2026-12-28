shader_type spatial;
// A frozen lake: dark, clear ice with cracks, and snow blown over it. At its
// shore it runs out under the snow.
render_mode blend_mix, depth_draw_always;

uniform sampler2D drifts : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.03, 0.12, 0.19);
uniform vec3 shallow : source_color = vec3(0.24, 0.45, 0.55);
uniform vec3 snow : source_color = vec3(0.8, 0.85, 0.93);

varying vec3 at;

vec2 hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// How close the edge between two cells is.
float crack(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	float first = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 step_ = vec2(float(x), float(y));
			float gap = length(step_ + hash(cell + step_) - part);
			second = gap < first ? first : min(second, gap);
			first = min(first, gap);
		}
	}
	return second - first;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 place = at.xz;
	vec2 bend = texture(drifts, place * 0.03).rg - 0.5;
	float big = crack(place * 0.11 + bend * 0.7);
	float small = crack(place * 0.45 + bend * 1.6);
	float lines = smoothstep(0.035, 0.0, big) + smoothstep(0.05, 0.0, small) * 0.4;
	float cloudy = texture(drifts, place * 0.017 + 0.3).r;
	float cover = smoothstep(0.5, 0.72, texture(drifts, place * vec2(0.012, 0.022)).r + (texture(drifts, place * 0.11).r - 0.5) * 0.3);
	float shore = length(UV - 0.5) * 2.0;
	float edge = smoothstep(1.0, 0.86, shore + (texture(drifts, place * 0.05).r - 0.5) * 0.25);
	cover = max(cover, smoothstep(0.8, 0.95, shore));
	vec3 ice = mix(deep, shallow, cloudy * 0.7) + vec3(0.45, 0.6, 0.68) * clamp(lines, 0.0, 1.0) * 0.55;
	ALBEDO = mix(ice, snow, cover);
	ROUGHNESS = mix(0.06 + lines * 0.25, 0.8, cover);
	SPECULAR = mix(0.75, 0.3, cover);
	ALPHA = edge;
}
