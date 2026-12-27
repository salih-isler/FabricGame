class_name TicketPanel
extends PanelContainer
## Koparılabilir sipariş fişi: sağdaki koçan delikli çizgiyle ayrılır.

const NOTCH := 9.0
const DASH := 7.0
const NOTCH_STEPS := 8

## Koçanın genişliği (sağdan).
var stub_width := 200.0


func _init() -> void:
	var margins := StyleBoxEmpty.new()
	margins.set_content_margin_all(12)
	add_theme_stylebox_override("panel", margins)


func _draw() -> void:
	var cut := size.x - stub_width
	var points := PackedVector2Array([Vector2.ZERO])
	_add_notch(points, Vector2(cut, 0), PI, 0.0)
	points.append(Vector2(size.x, 0))
	points.append(size)
	_add_notch(points, Vector2(cut, size.y), 0.0, -PI)
	points.append(Vector2(0, size.y))
	var lip := PackedVector2Array()
	for point in points:
		lip.append(point + Vector2(0, 2))
	draw_colored_polygon(lip, UiPalette.RULE)
	draw_colored_polygon(points, UiPalette.SLIP)
	var y := NOTCH + 5.0
	while y < size.y - NOTCH - DASH:
		draw_line(Vector2(cut, y), Vector2(cut, y + DASH), UiPalette.RULE, 2.0)
		y += DASH * 2.0


func _add_notch(points: PackedVector2Array, center: Vector2, from: float, to: float) -> void:
	for step in NOTCH_STEPS + 1:
		var angle := lerpf(from, to, step / float(NOTCH_STEPS))
		points.append(center + Vector2(cos(angle), sin(angle)) * NOTCH)
