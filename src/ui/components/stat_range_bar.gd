class_name StatRangeBar
extends Control
## Tahmini değer çubuğu: 0–100 arası zemin, bilinen aralık renkli bölüm; bilinmiyorsa soluk
## zemin ve ortada "?".

const BACK_COLOR := Color(0.1, 0.09, 0.08, 0.9)
const RANGE_COLOR := Color(0.89, 0.6, 0.25)
const UNKNOWN_COLOR := Color(0.6, 0.57, 0.52)

var known := false
var low := 0
var high := 100


func _init() -> void:
	custom_minimum_size = Vector2(90, 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_estimate(estimate: StatEstimate) -> void:
	known = estimate.known
	low = estimate.low
	high = estimate.high
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, BACK_COLOR)
	if not known:
		var font := get_theme_default_font()
		var font_size := int(size.y)
		var text_size := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var pos := Vector2((size.x - text_size.x) / 2.0, size.y - 1.0)
		draw_string(font, pos, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UNKNOWN_COLOR)
		return
	var from := size.x * low / 100.0
	var to := size.x * high / 100.0
	draw_rect(Rect2(Vector2(from, 0), Vector2(maxf(to - from, 2.0), size.y)), RANGE_COLOR)
