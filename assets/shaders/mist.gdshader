shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Soft sheets of purple mist for looking at the villa from afar. They turn
// to the viewer and fade away before he reaches them.

uniform sampler2D puffs : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform float thickness = 0.5;
uniform float daylight = 0.5;
uniform vec3 night_tint : source_color = vec3(0.36, 0.20, 0.50);
uniform vec3 day_tint : source_color = vec3(0.70, 0.60, 0.88);

// Metres from the eye where a sheet begins to show, and where it shows fully.
uniform vec2 nears = vec2(22.0, 55.0);

varying flat float seed;
varying flat float nearness;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	seed = fract(middle.x * 0.13 + middle.z * 0.07) * 9.0;
	vec3 to_eye = CAMERA_POSITION_WORLD - middle;
	nearness = smoothstep(nears.x, nears.y, length(to_eye));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to_eye));
	vec3 world = middle + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	float drift = texture(puffs, UV * vec2(0.7, 0.16) + vec2(seed + TIME * 0.005, seed)).r;
	drift = mix(drift, texture(puffs, UV * vec2(1.6, 0.35) + vec2(seed - TIME * 0.008, seed * 2.0)).r, 0.4);
	vec2 out_ = abs(UV - vec2(0.5, 0.6)) * vec2(2.0, 1.7);
	float shape = (1.0 - smoothstep(0.35, 1.0, out_.x)) * (1.0 - smoothstep(0.1, 0.85, out_.y));
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	ALBEDO = mix(night_tint, day_tint, clamp(daylight * 1.6, 0.0, 1.0));
	ALPHA = shape * smoothstep(0.25, 0.75, drift) * thickness * nearness * 0.42 * clamp(gap / 3.0, 0.0, 1.0);
	ALPHA = min(ALPHA, 0.6);
}
