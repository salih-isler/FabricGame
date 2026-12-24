class_name PlacementOverlay
extends Node2D
## Makine yerleştirme modunda boş hücreleri yanıp sönen yeşil elmaslarla gösterir.

const FILL_COLOR := Color(0.3, 0.9, 0.4, 0.22)
const EDGE_COLOR := Color(0.4, 1.0, 0.5, 0.8)

var _grid: IsoGrid
var _cells: Array[Vector2i] = []
var _time := 0.0


func show_cells(grid: IsoGrid, cells: Array[Vector2i]) -> void:
	_grid = grid
	_cells = cells.duplicate()
	set_process(not _cells.is_empty())
	queue_redraw()


func is_active() -> bool:
	return not _cells.is_empty()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if _grid == null:
		return
	var pulse := 0.75 + 0.25 * sin(_time * 4.0)
	var half := Vector2(_grid.tile_size) / 2.0 * 0.92
	for cell in _cells:
		var points := IsoDraw.diamond_points(_grid.cell_to_world(cell), half)
		draw_colored_polygon(points, Color(FILL_COLOR, FILL_COLOR.a * pulse))
		points.append(points[0])
		draw_polyline(points, Color(EDGE_COLOR, EDGE_COLOR.a * pulse), 2.0)
