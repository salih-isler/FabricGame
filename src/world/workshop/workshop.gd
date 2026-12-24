class_name Workshop
extends Node2D
## Atölye odası: izometrik zemini çizer, istasyonları ve biten ürün yığınını yerleştirir,
## üretim sistemini dinleyerek istasyonları ve taşınan ürünleri günceller.

const FLOOR_SOURCE_ID := 0
const LIGHT_TILE := Vector2i(0, 0)
const DARK_TILE := Vector2i(1, 0)
const STATION_SCENE := preload("res://src/entities/station/station.tscn")
const PILE_SCENE := preload("res://src/entities/finished_pile/finished_pile.tscn")
const ITEM_SCENE := preload("res://src/entities/product_item/product_item.tscn")

## Sahne tek başına açıldığında kullanılan oda boyutu. Oyunda setup() ile
## data/config/game.json içindeki "workshop_size" verilir.
@export var grid_size: Vector2i = Vector2i(12, 10)

var grid: IsoGrid
var stations: Dictionary[StringName, Station] = {}
var finished_pile: FinishedPile
var _production: ProductionSystem

@onready var _floor: TileMapLayer = $Floor
## Derinlik sıralı (y-sort) katman: istasyonlar, yığın, ileride işçiler.
@onready var _objects: Node2D = $Objects
## Taşınan ürünler; her şeyin üstünde çizilir.
@onready var _moving_items: Node2D = $MovingItems


func _ready() -> void:
	rebuild(grid_size)


## Odayı verideki boyutla kurar; istasyonları ve yığını yerleşim dosyasındaki hücrelere koyar.
func setup(data: GameData) -> void:
	rebuild(data.config.workshop_size)
	_clear_objects()
	for station_id in data.layout.station_cells:
		if data.stations.has(station_id):
			_add_station(data.stations[station_id], data.layout.station_cells[station_id])
	finished_pile = PILE_SCENE.instantiate()
	_objects.add_child(finished_pile)
	finished_pile.position = grid.cell_to_world(data.layout.output_cell)


func bind_production(production: ProductionSystem) -> void:
	_production = production
	production.station_progressed.connect(_on_station_progressed)
	production.job_queued.connect(_on_job_queued)
	production.job_started.connect(_on_job_started)
	production.job_moved.connect(_on_job_moved)
	production.job_finished.connect(_on_job_finished)
	for station_id in stations:
		_refresh_station(station_id)
	finished_pile.set_count(production.finished.size())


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


func _clear_objects() -> void:
	for child in _objects.get_children():
		child.queue_free()
	stations.clear()
	finished_pile = null


func _refresh_station(station_id: StringName) -> void:
	if not stations.has(station_id):
		return
	var state := _production.stations[station_id]
	stations[station_id].set_progress(state.progress_ratio(), state.is_busy())
	stations[station_id].set_queue_count(state.queue.size())


func _spawn_item(from: Vector2, to: Vector2) -> ProductItem:
	var item: ProductItem = ITEM_SCENE.instantiate()
	_moving_items.add_child(item)
	item.travel(from, to)
	return item


func _on_station_progressed(station_id: StringName, _ratio: float) -> void:
	_refresh_station(station_id)


func _on_job_queued(_job: ProductionJob, station_id: StringName) -> void:
	_refresh_station(station_id)


func _on_job_started(_job: ProductionJob, station_id: StringName) -> void:
	_refresh_station(station_id)


func _on_job_moved(_job: ProductionJob, from_station: StringName, to_station: StringName) -> void:
	_refresh_station(from_station)
	_spawn_item(stations[from_station].top_point(), stations[to_station].top_point())


func _on_job_finished(_job: ProductionJob, from_station: StringName) -> void:
	_refresh_station(from_station)
	var item := _spawn_item(stations[from_station].top_point(), finished_pile.drop_point())
	item.arrived.connect(func() -> void: finished_pile.set_count(_production.finished.size()))
