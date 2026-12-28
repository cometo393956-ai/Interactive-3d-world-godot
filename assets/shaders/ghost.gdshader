shader_type spatial;
// A pale violet ghost: see-through, brighter at its edges, and fading away
// towards the hem, where the air tears at it.
render_mode blend_mix, depth_prepass_alpha, cull_disabled, shadows_disabled;

uniform sampler2D look : source_color, hint_default_white;
uniform vec4 tint : source_color = vec4(0.72, 0.62, 1.0, 1.0);
uniform vec4 rim : source_color = vec4(0.55, 0.3, 1.0, 1.0);
uniform float glow = 1.5;
uniform float cutout = 0.0;
uniform float body = 0.62;
instance uniform float fade = 1.0;
instance uniform float flash = 0.0;

varying vec3 spot;

float speck(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

float mist(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(speck(cell), speck(cell + vec2(1.0, 0.0)), part.x),
			mix(speck(cell + vec2(0.0, 1.0)), speck(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void vertex() {
	spot = VERTEX;
	float low = clamp(1.0 - VERTEX.y / 0.9, 0.0, 1.0);
	VERTEX.x += sin(TIME * 2.3 + VERTEX.y * 6.0) * 0.06 * low;
	VERTEX.z += (cos(TIME * 1.7 + VERTEX.y * 5.0) * 0.05 + 0.18) * low;
}

void fragment() {
	vec4 cloth = texture(look, UV);
	float light = dot(cloth.rgb, vec3(0.35, 0.5, 0.15));
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	float torn = mist(vec2(atan(spot.x, spot.z) * 5.0, spot.y * 7.0 - TIME * 0.9));
	float hem = smoothstep(0.02, 0.75, spot.y - torn * 0.35);
	ALBEDO = mix(tint.rgb * (0.25 + 0.9 * light), vec3(1.0), flash);
	EMISSION = (tint.rgb * light * 0.22 + rim.rgb * edge * glow) * fade + vec3(flash * 0.5);
	ROUGHNESS = 0.9;
	ALPHA = clamp((body + edge * 0.4) * hem * fade, 0.0, 1.0) * (cutout > 0.5 ? smoothstep(0.3, 0.6, cloth.a) : 1.0);
}
