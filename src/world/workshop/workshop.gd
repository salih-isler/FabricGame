class_name Workshop
extends Node2D
## Atölye odası: izometrik zemini çizer ve ızgara bilgisini dışarıya verir.

const FLOOR_SOURCE_ID := 0
const LIGHT_TILE := Vector2i(0, 0)
const DARK_TILE := Vector2i(1, 0)

## Sahne tek başına açıldığında kullanılan oda boyutu. Oyunda rebuild() ile
## data/config/game.json içindeki "workshop_size" verilir.
@export var grid_size: Vector2i = Vector2i(12, 10)

var grid: IsoGrid

@onready var _floor: TileMapLayer = $Floor


func _ready() -> void:
	rebuild(grid_size)


func rebuild(size: Vector2i) -> void:
	grid_size = size
	grid = IsoGrid.new(_floor.tile_set.tile_size, grid_size)
	_floor.clear()
	for cell in grid.cells():
		var tile := LIGHT_TILE if (cell.x + cell.y) % 2 == 0 else DARK_TILE
		_floor.set_cell(cell, FLOOR_SOURCE_ID, tile)


func get_world_rect() -> Rect2:
	return grid.world_rect()


func get_center() -> Vector2:
	return grid.world_rect().get_center()
