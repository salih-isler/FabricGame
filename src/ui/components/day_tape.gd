class_name DayTape
extends Control
## Günün çelik metresi: iş günü ilerledikçe sarı metre soldan çekilir, ucu şimdiki saattir.

const HEIGHT := 22.0
const SIDE := 10.0
const TICK_MINUTES := 15
const FONT_SIZE := 13
const HOOK_SIZE := Vector2(7, 27)
const TRACK := Color("0f2234")
const HOOK := Color("cfd8dc")

var _time: TimeSystem


func _init() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind(time: TimeSystem) -> void:
	_time = time
	time.minute_passed.connect(queue_redraw.unbind(1))
	time.phase_changed.connect(queue_redraw.unbind(1))
	queue_redraw()


## Günün ne kadarı geçti (0–1)?
func ratio() -> float:
	if _time == null:
		return 0.0
	var length := float(_time.work_end - _time.work_start)
	return clampf((_time.minute_of_day - _time.work_start) / length, 0.0, 1.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TRACK)
	if _time == null:
		return
	var tip := _x_at(ratio())
	draw_rect(Rect2(0, 0, tip, size.y), UiPalette.TAPE)
	draw_rect(Rect2(0, size.y - 2.0, tip, 2.0), UiPalette.TAPE.darkened(0.3))
	var font := get_theme_font("font", &"HeadLabel")
	for minute in range(_time.work_start, _time.work_end + 1, TICK_MINUTES):
		var x := _x_at(inverse_lerp(_time.work_start, _time.work_end, minute))
		var pulled := x <= tip
		var color := UiPalette.INK if pulled else Color(UiPalette.PAPER, 0.35)
		var on_hour := minute % TimeSystem.MINUTES_PER_HOUR == 0
		draw_line(Vector2(x, 0), Vector2(x, 12.0 if on_hour else 6.0), color, 2.0)
		if on_hour and minute < _time.work_end:
			var at := Vector2(x + 5.0, size.y - 5.0)
			var hour := str(minute / TimeSystem.MINUTES_PER_HOUR)
			draw_string(font, at, hour, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
	draw_rect(Rect2(Vector2(tip, 0), HOOK_SIZE), HOOK)
	draw_rect(Rect2(tip, HOOK_SIZE.y - 5.0, HOOK_SIZE.x, 5.0), UiPalette.BAD)


func _x_at(at: float) -> float:
	return lerpf(SIDE, size.x - SIDE - HOOK_SIZE.x, at)
