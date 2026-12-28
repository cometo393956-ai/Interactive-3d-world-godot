shader_type fog;
// Fog that is thick at the ankles and gone above the head, in slow drifts.

uniform sampler2D puffs : repeat_enable;
uniform vec3 tint : source_color = vec3(0.56, 0.36, 0.86);
uniform vec3 glow : source_color = vec3(0.72, 0.40, 0.80);
uniform float thickness = 0.5;
// Faint light of its own, so it can be seen in the dark.
uniform float glow_strength = 0.3;
uniform float densest = 0.6;
// How fast it thins out going up.
uniform float thinning = 2.0;

void fog() {
	float height = max(UVW.y * SIZE.y - 1.0, 0.0);
	vec2 at = WORLD_POSITION.xz;
	float drift = texture(puffs, at * 0.021 + vec2(TIME * 0.006, TIME * 0.003)).r;
	drift += texture(puffs, at * 0.057 - vec2(TIME * 0.009, -TIME * 0.007)).r * 0.6;
	drift = smoothstep(0.55, 1.05, drift);
	vec2 edge = abs(UVW.xz - 0.5) * 2.0;
	float inside = 1.0 - smoothstep(0.72, 1.0, max(max(edge.x, edge.y), length(edge) * 0.85));
	float amount = exp(-height * mix(thinning * 1.3, thinning * 0.6, drift)) * mix(0.12, 1.3, drift) * inside * thickness;
	DENSITY = amount * densest;
	ALBEDO = tint;
	EMISSION = glow * amount * glow_strength;
}
