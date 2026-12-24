class_name Workshop
extends Node2D
## Atölye odası: izometrik zemini çizer, istasyonları yerleştirir ve ızgara bilgisini verir.

const FLOOR_SOURCE_ID := 0
const LIGHT_TILE := Vector2i(0, 0)
const DARK_TILE := Vector2i(1, 0)
const STATION_SCENE := preload("res://src/entities/station/station.tscn")

## Sahne tek başına açıldığında kullanılan oda boyutu. Oyunda setup() ile
## data/config/game.json içindeki "workshop_size" verilir.
@export var grid_size: Vector2i = Vector2i(12, 10)

var grid: IsoGrid
var stations: Dictionary[StringName, Station] = {}

@onready var _floor: TileMapLayer = $Floor
## Derinlik sıralı (y-sort) katman: istasyonlar, ileride işçiler ve ürünler.
@onready var _objects: Node2D = $Objects


func _ready() -> void:
	rebuild(grid_size)


## Odayı verideki boyutla kurar ve istasyonları yerleşim dosyasındaki hücrelere koyar.
func setup(data: GameData) -> void:
	rebuild(data.config.workshop_size)
	_clear_stations()
	for station_id in data.layout.station_cells:
		if data.stations.has(station_id):
			_add_station(data.stations[station_id], data.layout.station_cells[station_id])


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


func _add_station(definition: StationDef, cell: Vector2i) -> void:
	var station: Station = STATION_SCENE.instantiate()
	_objects.add_child(station)
	station.tile_size = Vector2(grid.tile_size)
	station.setup(definition, cell, grid.cell_to_world(cell))
	stations[definition.id] = station


func _clear_stations() -> void:
	for station in stations.values():
		station.queue_free()
	stations.clear()
