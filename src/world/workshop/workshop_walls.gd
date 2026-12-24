class_name WorkshopWalls
extends Node2D
## Atölyenin arka iki duvarı (sol üst ve sağ üst kenarlar): sıva, süpürgelik ve pencereler.
## Geçici olarak kodla çizilir.

const WALL_HEIGHT := 150.0
const BASEBOARD_HEIGHT := 12.0
const LEFT_WALL_COLOR := Color(0.78, 0.72, 0.62)
const RIGHT_WALL_COLOR := Color(0.66, 0.6, 0.51)
const BASEBOARD_COLOR := Color(0.36, 0.27, 0.18)
const WINDOW_FRAME_COLOR := Color(0.32, 0.24, 0.16)
const WINDOW_GLASS_COLOR := Color(0.62, 0.8, 0.9)
const WINDOW_SHINE_COLOR := Color(0.85, 0.95, 1.0, 0.6)
const TOP_CAP_COLOR := Color(0.5, 0.45, 0.38)
## Kaç hücrede bir pencere.
const WINDOW_EVERY := 3

var _grid: IsoGrid


func setup(grid: IsoGrid) -> void:
	_grid = grid
	queue_redraw()


func _draw() -> void:
	if _grid == null:
		return
	var half := Vector2(_grid.tile_size) / 2.0
	var top := _grid.cell_to_world(Vector2i.ZERO) + Vector2(0, -half.y)
	var right_end := _grid.cell_to_world(Vector2i(_grid.size.x - 1, 0)) + Vector2(half.x, 0)
	var left_end := _grid.cell_to_world(Vector2i(0, _grid.size.y - 1)) + Vector2(-half.x, 0)
	_draw_wall(top, left_end, _grid.size.y, LEFT_WALL_COLOR)
	_draw_wall(top, right_end, _grid.size.x, RIGHT_WALL_COLOR)


func _draw_wall(from: Vector2, to: Vector2, cells: int, color: Color) -> void:
	var up := Vector2(0, -WALL_HEIGHT)
	draw_colored_polygon(PackedVector2Array([from, to, to + up, from + up]), color)
	# Yatay sıva çizgileri: duvara derinlik verir.
	for i in range(1, 5):
		var offset := up * (i / 5.0)
		draw_line(from + offset, to + offset, color.darkened(0.06), 1.0)
	var board := Vector2(0, -BASEBOARD_HEIGHT)
	draw_colored_polygon(PackedVector2Array([from, to, to + board, from + board]), BASEBOARD_COLOR)
	for i in range(1, cells, WINDOW_EVERY):
		_draw_window(from, to, (i + 0.15) / cells, (i + 0.85) / cells)
	var cap := Vector2(0, -6)
	draw_colored_polygon(
		PackedVector2Array([from + up, to + up, to + up + cap, from + up + cap]), TOP_CAP_COLOR
	)


func _draw_window(from: Vector2, to: Vector2, t0: float, t1: float) -> void:
	var a := from.lerp(to, t0)
	var b := from.lerp(to, t1)
	var low := Vector2(0, -WALL_HEIGHT * 0.38)
	var high := Vector2(0, -WALL_HEIGHT * 0.86)
	draw_colored_polygon(
		PackedVector2Array([a + low, b + low, b + high, a + high]), WINDOW_FRAME_COLOR
	)
	var pad := 4.0
	var direction := (b - a).normalized()
	var a2 := a + direction * pad
	var b2 := b - direction * pad
	var low2 := low + Vector2(0, -pad)
	var high2 := high + Vector2(0, pad)
	draw_colored_polygon(
		PackedVector2Array([a2 + low2, b2 + low2, b2 + high2, a2 + high2]), WINDOW_GLASS_COLOR
	)
	var mid := a2.lerp(b2, 0.5)
	draw_line(mid + low2, mid + high2, WINDOW_FRAME_COLOR, 3.0)
	var shine_a := a2.lerp(b2, 0.15)
	var shine_b := a2.lerp(b2, 0.35)
	draw_line(
		shine_a + high2 + Vector2(0, 6), shine_b + low2 + Vector2(0, -6), WINDOW_SHINE_COLOR, 2.0
	)
