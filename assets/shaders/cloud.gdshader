shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Banks of cloud at the edge of the world. They turn to the viewer and let
// him walk through.

uniform sampler2D puffs : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform vec3 color : source_color = vec3(0.8, 0.86, 0.95);

varying flat float seed;
varying flat float nearness;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	seed = fract(middle.x * 0.137 + middle.z * 0.071) * 7.0;
	vec3 to_eye = CAMERA_POSITION_WORLD - middle;
	nearness = smoothstep(4.0, 26.0, length(to_eye));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to_eye));
	vec3 world = middle + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	vec2 at = UV - vec2(0.5, 0.55);
	float puff = texture(puffs, UV * 0.55 + vec2(seed + TIME * 0.004, seed * 1.7)).r * 0.6
			+ texture(puffs, UV * 1.4 + vec2(seed * 2.1 - TIME * 0.007, seed)).r * 0.4;
	float body = smoothstep(1.0, 0.25, length(at * vec2(2.0, 2.15)) + (0.5 - puff) * 1.1);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	ALBEDO = color * mix(0.78, 1.08, puff) * mix(1.0, 0.86, UV.y);
	ALPHA = body * nearness * 0.92 * clamp(gap / 6.0, 0.0, 1.0);
}
