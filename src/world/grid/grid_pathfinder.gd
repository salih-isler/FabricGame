class_name GridPathfinder
extends RefCounted
## Atölye zemininde yol bulma: makinelerin, depo yığınının ve hurda kutusunun bulunduğu hücreler
## engeldir; işçiler bunların etrafından dolaşır. Godot'nun AStarGrid2D'si kullanılır.
## Çapraz adım yalnız iki yanı da boşsa atılır (köşe kesilmez).

var _astar := AStarGrid2D.new()
var _grid: IsoGrid


func _init(grid: IsoGrid) -> void:
	_grid = grid
	_astar.region = Rect2i(Vector2i.ZERO, grid.size)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()


func set_blocked(cells: Array[Vector2i]) -> void:
	_astar.fill_solid_region(_astar.region, false)
	for cell in cells:
		if _grid.has_cell(cell):
			_astar.set_point_solid(cell, true)


func is_blocked(cell: Vector2i) -> bool:
	return _grid.has_cell(cell) and _astar.is_point_solid(cell)


## Hücreden hücreye yol (başlangıç dahil). Başlangıç ya da hedef engelliyse de çalışır
## (işçi bir makinenin dibinden çıkıyor ya da ona gidiyor olabilir). Yol yoksa boş.
func cell_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not _grid.has_cell(from) or not _grid.has_cell(to):
		return result
	var from_solid := _astar.is_point_solid(from)
	var to_solid := _astar.is_point_solid(to)
	_astar.set_point_solid(from, false)
	_astar.set_point_solid(to, false)
	result.assign(_astar.get_id_path(from, to))
	_astar.set_point_solid(from, from_solid)
	_astar.set_point_solid(to, to_solid)
	return result


## Dünya noktasından noktaya yürünecek ara noktalar (ilk hücre atlanır, son nokta tam hedeftir).
## Aynı doğrultudaki ara noktalar birleştirilir. Izgara dışıysa ya da yol yoksa doğrudan hedef.
func route(from: Vector2, to: Vector2) -> Array[Vector2]:
	var cells := cell_path(_grid.world_to_cell(from), _grid.world_to_cell(to))
	var points: Array[Vector2] = []
	for index in range(1, cells.size() - 1):
		var step := cells[index] - cells[index - 1]
		var next_step := cells[index + 1] - cells[index]
		if step != next_step:
			points.append(_grid.cell_to_world(cells[index]))
	points.append(to)
	return points
