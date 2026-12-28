shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// A boot sole pressed into the snow. The map holds the slopes (RG), how
// deep it is (B) and where it covers the snow (A).

uniform sampler2D print_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(0.80, 0.85, 0.93);
uniform vec3 shade : source_color = vec3(0.33, 0.43, 0.62);
uniform float depth = 2.2;
uniform float now = 0.0;
uniform float life = 45.0;

varying flat vec4 info; // when it was made, 1 for a left foot, strength

void vertex() {
	info = INSTANCE_CUSTOM;
	if (info.y > 0.5) {
		UV.x = 1.0 - UV.x;
	}
	// A little towards the eye, so uneven snow never covers it.
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - world;
	world += to_eye * min(0.02, 0.25 / length(to_eye));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	float age = clamp((now - info.x) / life, 0.0, 1.0);
	float left = info.z * (1.0 - smoothstep(0.3, 1.0, age));
	vec4 print = texture(print_map, UV);
	vec2 slope = print.xy;
	if (info.y > 0.5) {
		slope.x = 1.0 - slope.x;
	}
	ALBEDO = mix(tint, shade, clamp(print.b * 1.25, 0.0, 1.0) * left);
	NORMAL_MAP = vec3(slope, 1.0);
	NORMAL_MAP_DEPTH = depth * left;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	ALPHA = print.a * left;
}
