shader_type spatial;
// Snow on the ground and on roofs. The texture is laid from above in world
// space, twice at different sizes, so its repeats do not show.

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D drift_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.83, 0.87, 0.94);
uniform vec3 shade : source_color = vec3(0.56, 0.65, 0.82);
uniform float tile_size = 2.4;
uniform float drift_size = 17.0;
uniform float depth = 1.3;
uniform float drift_depth = 0.8;
uniform float sparkle = 0.7;

varying vec3 world_position;
varying vec3 world_normal;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 near = world_position.xz / tile_size;
	vec2 far = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * world_position.xz / (tile_size * 3.7);
	vec2 drift = world_position.xz / drift_size;
	vec3 bumps = texture(drift_normal, drift).xyz * 2.0 - 1.0;
	float patchy = smoothstep(-0.25, 0.25, bumps.x + bumps.y * 0.5);
	float grain = mix(texture(albedo_map, near).g, texture(albedo_map, far).g, patchy);
	vec2 crust = mix(texture(normal_map, near).xy, texture(normal_map, far).xy, patchy) * 2.0 - 1.0;

	// The scan is a mid grey: keep only how it differs from that.
	float light = clamp(0.88 + (grain - 0.38) * 1.6, 0.0, 1.0);
	ALBEDO = mix(shade, tint, light) * mix(0.88, 1.0, patchy);
	vec3 slope = normalize(world_normal);
	slope.x += crust.x * depth + bumps.x * drift_depth;
	slope.z -= crust.y * depth + bumps.y * drift_depth;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(slope), 0.0)).xyz);

	// Single crystals catch the light as the view moves.
	float distance_fade = 1.0 - smoothstep(4.0, 16.0, length(VERTEX));
	vec2 cell = floor(world_position.xz * 90.0);
	vec3 look = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float glint = step(0.994, hash(cell)) * step(0.72, fract(hash(cell + 7.0) + dot(look, vec3(3.1, 2.3, 4.7))));
	ROUGHNESS = mix(0.72, 0.18, glint * distance_fade * sparkle);
	SPECULAR = mix(0.35, 1.0, glint * distance_fade * sparkle);
	BACKLIGHT = vec3(0.05, 0.07, 0.1);
}
