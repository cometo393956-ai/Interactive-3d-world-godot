shader_type canvas_item;
// A round glass with fine lines, dark all around.

uniform float shape = 1.778;
uniform vec4 glass : source_color = vec4(0.75, 0.9, 1.0, 0.05);
uniform float radius = 0.44;

void fragment() {
	vec2 at = (UV - 0.5) * vec2(shape, 1.0);
	float gap = length(at);
	float dark = smoothstep(radius - 0.004, radius + 0.004, gap);
	float ring = smoothstep(0.012, 0.0, abs(gap - radius));
	float shade = smoothstep(radius * 0.72, radius, gap) * 0.55;
	float line = min(abs(at.x), abs(at.y));
	float hair = smoothstep(0.0016, 0.0006, line) * step(0.012, gap);
	float thick = smoothstep(0.004, 0.003, line) * step(0.2, gap);
	vec3 color = mix(glass.rgb * 0.2, vec3(0.01, 0.012, 0.02), dark);
	float alpha = max(max(dark, shade), max(glass.a, max(hair * 0.75, thick * 0.9)));
	COLOR = vec4(mix(color, vec3(0.3, 0.55, 0.75), ring * 0.5), alpha);
}
