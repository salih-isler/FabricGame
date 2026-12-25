extends GutTest
## Yol bulma: işçiler makinelerin içinden geçmez, köşe kesmez, engelli uçlardan da çıkabilir.

var _grid: IsoGrid
var _paths: GridPathfinder


func before_each() -> void:
	_grid = IsoGrid.new(Vector2i(128, 64), Vector2i(8, 6))
	_paths = GridPathfinder.new(_grid)


func test_straight_line_when_free() -> void:
	var path := _paths.cell_path(Vector2i(0, 2), Vector2i(4, 2))
	assert_eq(path.size(), 5)
	assert_eq(path[0], Vector2i(0, 2))
	assert_eq(path[-1], Vector2i(4, 2))


func test_goes_around_blocked_cells() -> void:
	var wall: Array[Vector2i] = [Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)]
	_paths.set_blocked(wall)
	var path := _paths.cell_path(Vector2i(0, 2), Vector2i(4, 2))
	assert_false(path.is_empty())
	for cell in path:
		assert_false(cell in wall, "Engelden geçti: %s" % cell)


func test_no_corner_cutting() -> void:
	var blocked: Array[Vector2i] = [Vector2i(1, 0)]
	_paths.set_blocked(blocked)
	var path := _paths.cell_path(Vector2i(0, 0), Vector2i(1, 1))
	assert_eq(path, [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)] as Array[Vector2i])
	for index in range(1, path.size()):
		var step := path[index] - path[index - 1]
		if absi(step.x) == 1 and absi(step.y) == 1:
			assert_false(_paths.is_blocked(path[index - 1] + Vector2i(step.x, 0)), "Köşe kesildi")


func test_blocked_endpoints_still_route() -> void:
	var blocked: Array[Vector2i] = [Vector2i(0, 0), Vector2i(5, 5)]
	_paths.set_blocked(blocked)
	assert_false(_paths.cell_path(Vector2i(0, 0), Vector2i(5, 5)).is_empty())
	assert_true(_paths.is_blocked(Vector2i(0, 0)), "Uç engeli geri konur")


func test_route_ends_at_exact_target_and_merges_straight_runs() -> void:
	var target := _grid.cell_to_world(Vector2i(6, 2)) + Vector2(5, 3)
	var points := _paths.route(_grid.cell_to_world(Vector2i(0, 2)), target)
	assert_eq(points.size(), 1, "Düz yolda ara nokta kalmaz")
	assert_eq(points[-1], target)


func test_route_outside_grid_goes_direct() -> void:
	var target := Vector2(-5000, -5000)
	assert_eq(_paths.route(Vector2.ZERO, target), [target] as Array[Vector2])
