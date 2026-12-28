shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// A shaft of light that falls into a cave: a cone with soft edges and ends.

uniform vec3 color : source_color = vec3(0.45, 0.65, 1.0);
uniform float strength = 0.4;

void fragment() {
	float middle = pow(clamp(dot(normalize(NORMAL.xz), normalize(VIEW.xz)), 0.0, 1.0), 2.5);
	float ends = smoothstep(0.0, 0.18, UV.y) * smoothstep(0.5, 0.25, UV.y);
	ALBEDO = color * middle * ends * strength;
}
