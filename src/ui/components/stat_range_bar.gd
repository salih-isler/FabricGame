class_name StatRangeBar
extends Control
## Değer çubuğu (0–100): kesin bilinen kısım (sıfırdan tahminin alt sınırına) koyu yeşil dolu,
## henüz belirsiz kısım (alt ile üst sınır arası) çizgili. Değer tam bilinince çubuk o değere
## kadar tek renk yeşildir (ör. hız 45 → 45'e kadar). Hiç bilinmiyorsa soluk zemin ve "?".

const BACK_COLOR := Color("d3dee2")
const FILL_COLOR := UiPalette.GOOD
const UNSURE_COLOR := Color("a9d3b9")
const TICK_COLOR := Color(1, 1, 1, 0.55)
const UNKNOWN_COLOR := UiPalette.MUTED
const HATCH_GAP := 6.0
## Aralık bu kadar dar veya daha darsa değer kesin sayılır.
const EXACT_WIDTH := 2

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


## Koyu yeşilin dolduğu değer: kesin bilinen alt sınır, değer tam biliniyorsa değerin kendisi.
func filled_to() -> int:
	if not known:
		return 0
	if is_exact():
		return roundi((low + high) / 2.0)
	return low


func is_exact() -> bool:
	return known and high - low <= EXACT_WIDTH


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
	var sure := filled_to()
	var sure_x := size.x * sure / 100.0
	draw_rect(Rect2(Vector2.ZERO, Vector2(sure_x, size.y)), FILL_COLOR)
	if not is_exact():
		var high_x := size.x * high / 100.0
		draw_rect(Rect2(Vector2(sure_x, 0), Vector2(high_x - sure_x, size.y)), UNSURE_COLOR)
		var x := sure_x
		while x + size.y <= high_x:
			draw_line(Vector2(x, size.y), Vector2(x + size.y, 0), FILL_COLOR, 1.5)
			x += HATCH_GAP
	for quarter: int in [25, 50, 75]:
		var x := size.x * quarter / 100.0
		draw_line(Vector2(x, 0), Vector2(x, size.y), TICK_COLOR, 1.0)
