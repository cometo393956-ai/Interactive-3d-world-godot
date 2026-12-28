shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;
// A soft point of light that always faces the camera.

uniform vec3 color : source_color = vec3(0.4, 0.7, 1.0);
uniform float strength = 2.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	float edge = length(UV - 0.5) * 2.0;
	float soft = pow(max(1.0 - edge, 0.0), 2.0) + smoothstep(0.35, 0.1, edge);
	ALBEDO = color * strength * soft * COLOR.a;
}
