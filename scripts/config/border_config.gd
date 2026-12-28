class_name BorderConfig
extends Resource
## The clouds at the edge of the land. Edit data/config/border.tres.

## Metres from the end of the land where the clouds begin.
@export var width := 45.0
## Health lost each second at their edge and deep inside.
@export var drain := Vector2(6.0, 45.0)

@export_group("Look")
@export var rows := 3
@export var row_gap := 13.0
@export var sizes := Vector2(26.0, 42.0)
@export_range(0.0, 1.0) var whiteness := 0.35
