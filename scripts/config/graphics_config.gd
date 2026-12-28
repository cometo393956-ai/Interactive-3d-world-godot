class_name GraphicsConfig
extends Resource
## One graphics setting. The files are in data/graphics/, from low to ultra.

@export var title := "High"

@export_group("Picture")
## Below 1 the world is drawn smaller and made sharp again.
@export_range(0.25, 1.0) var scale := 1.0
@export var msaa := Viewport.MSAA_2X
## Cheap smoothing of edges.
@export var smooths_edges := false
## Higher drops small details sooner, in pixels.
@export var detail_loss := 1.0

@export_group("Light")
## Soft shade in corners, and light that bounces a little.
@export var corner_shade := true
@export var bounce_light := false
@export var glow := true
## Size of the shadow pictures of the sun and of all lamps.
@export var sun_shadow := 4096
@export var lamp_shadow := 4096
@export var shadow_softness := RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
## Compared with the normal distance.
@export var shadow_reach := 1.0

@export_group("Air")
## Fog that light shines through. Thin haze is always there.
@export var thick_fog := true
## How finely that fog is drawn: across the screen and into the distance.
@export var fog_grid := Vector2i(64, 64)
@export_range(0.1, 1.0) var snowflakes := 1.0

@export_group("Forest")
## Distance at which trees and shrubs get simpler, compared with normal.
@export var forest_reach := 1.0
