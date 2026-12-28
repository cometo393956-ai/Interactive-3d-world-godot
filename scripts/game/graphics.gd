class_name Graphics
extends RefCounted
## Turns a graphics setting into what the engine draws. Nodes of the group
## "graphics" are told through their use_graphics(level).

const GROUP := &"graphics"

static var levels: Array[GraphicsConfig] = [preload("res://data/graphics/low.tres"), preload("res://data/graphics/medium.tres"),
		preload("res://data/graphics/high.tres"), preload("res://data/graphics/ultra.tres")]


static func level() -> GraphicsConfig:
	return levels[clampi(Settings.graphics, 0, levels.size() - 1)]


static func apply() -> void:
	var now := level()
	var tree := Engine.get_main_loop() as SceneTree
	var view := tree.root
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if now.scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = now.scale
	view.msaa_3d = now.msaa
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if now.smooths_edges else Viewport.SCREEN_SPACE_AA_DISABLED
	view.mesh_lod_threshold = now.detail_loss
	view.positional_shadow_atlas_size = now.lamp_shadow
	RenderingServer.directional_shadow_atlas_set_size(now.sun_shadow, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(now.shadow_softness)
	RenderingServer.positional_soft_shadow_filter_set_quality(now.shadow_softness)
	RenderingServer.environment_set_volumetric_fog_volume_size(now.fog_grid.x, now.fog_grid.y)
	tree.call_group(GROUP, &"use_graphics", now)


## For scenes that have nothing of their own to change.
static func dress(air: Environment, now: GraphicsConfig) -> void:
	air.ssao_enabled = now.corner_shade
	air.ssil_enabled = now.bounce_light
	air.glow_enabled = now.glow
	air.volumetric_fog_enabled = now.thick_fog
