extends GutTest
## Atölye sahnesinin zemini doğru kurduğunu ve IsoGrid'in TileMapLayer ile uyuştuğunu doğrular.

const WORKSHOP_SCENE := preload("res://src/world/workshop/workshop.tscn")

var _workshop: Workshop


func before_each() -> void:
	_workshop = WORKSHOP_SCENE.instantiate()
	add_child_autofree(_workshop)


func test_floor_fills_whole_grid() -> void:
	var floor_layer: TileMapLayer = _workshop.get_node("Floor")
	var expected := _workshop.grid_size.x * _workshop.grid_size.y
	assert_eq(floor_layer.get_used_cells().size(), expected)


func test_iso_grid_matches_tile_map_layer() -> void:
	var floor_layer: TileMapLayer = _workshop.get_node("Floor")
	for cell in _workshop.grid.cells():
		assert_eq(_workshop.grid.cell_to_world(cell), floor_layer.map_to_local(cell))


func test_world_to_cell_matches_tile_map_layer() -> void:
	var floor_layer: TileMapLayer = _workshop.get_node("Floor")
	var rect := _workshop.get_world_rect()
	# Kesirli adım ve başlangıç: iki hücrenin tam sınırına (yuvarlama eşitliği) denk gelmemek için.
	# Sınır üzerindeki noktalarda iki uygulama farklı komşuyu seçebilir; bu oyun için önemsizdir.
	var step := Vector2(37.3, 23.7)
	var point := rect.position + Vector2(0.13, 0.29)
	while point.y < rect.end.y:
		point.x = rect.position.x + 0.13
		while point.x < rect.end.x:
			assert_eq(_workshop.grid.world_to_cell(point), floor_layer.local_to_map(point))
			point.x += step.x
		point.y += step.y


func test_floor_uses_checker_pattern() -> void:
	var floor_layer: TileMapLayer = _workshop.get_node("Floor")
	assert_eq(floor_layer.get_cell_atlas_coords(Vector2i(0, 0)), Workshop.LIGHT_TILE)
	assert_eq(floor_layer.get_cell_atlas_coords(Vector2i(1, 0)), Workshop.DARK_TILE)
	assert_eq(floor_layer.get_cell_atlas_coords(Vector2i(1, 1)), Workshop.LIGHT_TILE)
