class_name WorkshopWalls
extends Node2D
## Atölyenin arka iki duvarı (sol üst ve sağ üst kenarlar): sıva, süpürgelik, pencereler ve
## süslemeler (görev 5.2): oyun saatini gösteren duvar saati, günü gösteren takvim ve babanın
## siyah kurdeleli fotoğrafı. Kodla çizilir.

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

const CLOCK_RADIUS := 15.0
const CLOCK_FACE := Color(0.96, 0.93, 0.84)
const CLOCK_RIM := Color(0.3, 0.22, 0.15)
const HAND_COLOR := Color(0.12, 0.1, 0.08)
const CALENDAR_PAPER := Color(0.97, 0.96, 0.92)
const CALENDAR_HEADER := Color(0.75, 0.2, 0.18)
const PHOTO_FRAME := Color(0.42, 0.29, 0.16)
const PHOTO_SEPIA := Color(0.78, 0.68, 0.52)
const PHOTO_FIGURE := Color(0.46, 0.37, 0.27)
const RIBBON := Color(0.08, 0.08, 0.08)

var _grid: IsoGrid
var _minute_of_day := 8 * 60
var _day := 1
var _cells := Vector2i.ONE
var _top := Vector2.ZERO
var _left_end := Vector2.ZERO
var _right_end := Vector2.ZERO


func setup(grid: IsoGrid) -> void:
	_grid = grid
	queue_redraw()


func bind_time(time: TimeSystem) -> void:
	_minute_of_day = time.minute_of_day
	_day = time.day
	time.minute_passed.connect(_on_minute_passed)
	time.day_started.connect(_on_day_started)
	queue_redraw()


func _on_minute_passed(minute_of_day: int) -> void:
	_minute_of_day = minute_of_day
	# Yelkovan dakikada bir oynar ama saniyede onlarca kez yeniden çizmeye gerek yok.
	if minute_of_day % 5 == 0:
		queue_redraw()


func _on_day_started(day: int) -> void:
	_day = day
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
	_top = top
	_left_end = left_end
	_right_end = right_end
	_cells = _grid.size
	_on_wall(false, 3.0 / _cells.y, 0.6, _draw_photo)
	_on_wall(true, 3.0 / _cells.x, 0.62, _draw_clock)
	_on_wall(true, 6.0 / _cells.x, 0.58, _draw_calendar)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Duvar düzlemine çizer: yerel x duvar boyunca, yerel y dikey (yukarı negatif).
func _on_wall(right_wall: bool, t: float, height_ratio: float, painter: Callable) -> void:
	var end := _right_end if right_wall else _left_end
	var origin := _top.lerp(end, t) + Vector2(0, -WALL_HEIGHT * height_ratio)
	var along := (end - _top).normalized()
	draw_set_transform_matrix(Transform2D(along, Vector2.DOWN, origin))
	painter.call()


func _draw_clock() -> void:
	draw_circle(Vector2.ZERO, CLOCK_RADIUS + 2.5, CLOCK_RIM)
	draw_circle(Vector2.ZERO, CLOCK_RADIUS, CLOCK_FACE)
	for i in 12:
		var angle := TAU * i / 12.0
		var direction := Vector2(sin(angle), -cos(angle))
		var inner := 0.78 if i % 3 == 0 else 0.86
		draw_line(direction * CLOCK_RADIUS * inner, direction * CLOCK_RADIUS * 0.95, CLOCK_RIM, 1.0)
	var hours := (_minute_of_day / 60.0) / 12.0
	var minutes := (_minute_of_day % 60) / 60.0
	var hour_hand := Vector2(sin(TAU * hours), -cos(TAU * hours)) * CLOCK_RADIUS * 0.5
	var minute_hand := Vector2(sin(TAU * minutes), -cos(TAU * minutes)) * CLOCK_RADIUS * 0.8
	draw_line(Vector2.ZERO, hour_hand, HAND_COLOR, 2.0)
	draw_line(Vector2.ZERO, minute_hand, HAND_COLOR, 1.2)
	draw_circle(Vector2.ZERO, 1.6, HAND_COLOR)


func _draw_calendar() -> void:
	var page := Rect2(-13, -16, 26, 30)
	draw_rect(page, CALENDAR_PAPER)
	draw_rect(Rect2(page.position, Vector2(page.size.x, 8)), CALENDAR_HEADER)
	draw_rect(page, CLOCK_RIM, false, 1.0)
	var font := ThemeDB.fallback_font
	var text := str(_day)
	var font_size := 14
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(
		font, Vector2(-width / 2.0, 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, HAND_COLOR
	)


func _draw_photo() -> void:
	var frame := Rect2(-15, -19, 30, 36)
	draw_rect(frame, PHOTO_FRAME)
	draw_rect(frame.grow(-3.5), PHOTO_SEPIA)
	# Babanın silueti: baş ve omuzlar.
	draw_circle(Vector2(0, -5), 5.0, PHOTO_FIGURE)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-10, 13.5), Vector2(-7, 3), Vector2(7, 3), Vector2(10, 13.5)]),
		PHOTO_FIGURE
	)
	# Köşede siyah kurdele.
	draw_colored_polygon(
		PackedVector2Array([Vector2(7, -19), Vector2(15, -19), Vector2(15, -11)]), RIBBON
	)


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
