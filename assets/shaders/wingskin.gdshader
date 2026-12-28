shader_type spatial;
render_mode cull_disabled;
// Old, torn skin between the bones of a wing.

uniform sampler2D holes : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.13, 0.10, 0.10);

void fragment() {
	float worn = texture(holes, UV * 0.55).r;
	float fine = texture(holes, UV * 2.3).r;
	if (worn * 0.75 + fine * 0.25 < 0.42) {
		discard;
	}
	ALBEDO = color * mix(0.6, 1.5, fine);
	ROUGHNESS = 0.8;
	BACKLIGHT = vec3(0.12, 0.08, 0.07);
}
