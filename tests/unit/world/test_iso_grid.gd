extends GutTest

const TILE := Vector2i(128, 64)

var _grid: IsoGrid


func before_each() -> void:
	_grid = IsoGrid.new(TILE, Vector2i(12, 10))


func test_origin_cell_center() -> void:
	assert_eq(_grid.cell_to_world(Vector2i(0, 0)), Vector2(64, 32))


func test_neighbour_cells_follow_diamond_layout() -> void:
	assert_eq(_grid.cell_to_world(Vector2i(1, 0)), Vector2(128, 64))
	assert_eq(_grid.cell_to_world(Vector2i(0, 1)), Vector2(0, 64))
	assert_eq(_grid.cell_to_world(Vector2i(1, 1)), Vector2(64, 96))


func test_world_to_cell_round_trip() -> void:
	for cell in _grid.cells():
		assert_eq(_grid.world_to_cell(_grid.cell_to_world(cell)), cell)


func test_world_to_cell_near_edges() -> void:
	# Elmas kenarının hemen içindeki noktalar aynı hücreye düşer.
	var center := _grid.cell_to_world(Vector2i(3, 2))
	assert_eq(_grid.world_to_cell(center + Vector2(60, 0)), Vector2i(3, 2))
	assert_eq(_grid.world_to_cell(center + Vector2(0, -30)), Vector2i(3, 2))
	# Kenarın hemen dışındaki nokta komşu hücreye düşer.
	assert_eq(_grid.world_to_cell(center + Vector2(68, 0)), Vector2i(4, 1))


func test_has_cell() -> void:
	assert_true(_grid.has_cell(Vector2i(0, 0)))
	assert_true(_grid.has_cell(Vector2i(11, 9)))
	assert_false(_grid.has_cell(Vector2i(12, 0)))
	assert_false(_grid.has_cell(Vector2i(0, -1)))


func test_cells_count() -> void:
	assert_eq(_grid.cells().size(), 120)


func test_world_rect_single_cell() -> void:
	var single := IsoGrid.new(TILE, Vector2i(1, 1))
	assert_eq(single.world_rect(), Rect2(0, 0, 128, 64))


func test_world_rect_contains_all_cell_centers() -> void:
	var rect := _grid.world_rect()
	for cell in _grid.cells():
		assert_true(rect.has_point(_grid.cell_to_world(cell)), "%s dışarıda" % cell)
