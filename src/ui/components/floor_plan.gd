class_name FloorPlan
extends Control
## Atölyenin krokisi: şimdiki alan dolu, genişleyince eklenecek alan taralı.

var _now := Vector2i.ONE
var _next := Vector2i.ONE


func _init() -> void:
	custom_minimum_size = Vector2(462, 336)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_sizes(now: Vector2i, next: Vector2i) -> void:
	_now = now
	_next = next
	queue_redraw()


func _draw() -> void:
	var cell := floorf(minf(size.x / _next.x, size.y / _next.y))
	var whole := Vector2(_next) * cell
	var origin := Vector2(0, (size.y - whole.y) / 2.0).floor()
	var current := Vector2(_now) * cell
	draw_rect(Rect2(origin, whole), UiPalette.SLIP)
	var stripe := UiPalette.TAPE
	for x in _next.x:
		for y in _next.y:
			var at := origin + Vector2(x, y) * cell
			if x < _now.x and y < _now.y:
				continue
			draw_line(at + Vector2(0, cell), at + Vector2(cell, 0), stripe, 2.0)
	draw_rect(Rect2(origin, current), UiPalette.PEOPLE)
	for x in _next.x + 1:
		var from := origin + Vector2(x * cell, 0)
		draw_line(from, from + Vector2(0, whole.y), Color(UiPalette.INK, 0.12), 1.0)
	for y in _next.y + 1:
		var from := origin + Vector2(0, y * cell)
		draw_line(from, from + Vector2(whole.x, 0), Color(UiPalette.INK, 0.12), 1.0)
	draw_rect(Rect2(origin, current), UiPalette.INK, false, 3.0)
	draw_rect(Rect2(origin, whole), UiPalette.INK, false, 3.0)
	var font := get_theme_font("font", &"HeadLabel")
	var text := "%d×%d" % [_now.x, _now.y]
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var middle := origin + current / 2.0 + Vector2(-width / 2.0, 9)
	draw_string(font, middle, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UiPalette.INK)
