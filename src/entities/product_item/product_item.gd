class_name ProductItem
extends Node2D
## Bir istasyondan diğerine taşınan ürünün geçici görüntüsü: küçük ahşap renkli küp.
## Hedefe vardığında kendini siler.

signal arrived

const SIZE := Vector2(26, 13)
const HEIGHT := 14.0
const COLOR := Color(0.87, 0.72, 0.5)
const DEFECT_COLOR := Color(0.75, 0.42, 0.35)

## Taşıma süresi (gerçek saniye). Oyun hızından bağımsızdır; yalnızca görseldir.
@export var travel_seconds: float = 0.35

var color := COLOR


func travel(from: Vector2, to: Vector2) -> void:
	global_position = from
	var tween := create_tween()
	tween.tween_property(self, "global_position", to, travel_seconds)
	tween.tween_callback(_on_arrived)


func _on_arrived() -> void:
	arrived.emit()
	queue_free()


func _draw() -> void:
	draw_item_cube(self, Vector2.ZERO, color)


## Küpü verilen düğüme çizer; biten ürün yığını da aynı görünümü kullanır.
static func draw_item_cube(canvas: CanvasItem, base: Vector2, color: Color = COLOR) -> void:
	var half := SIZE / 2.0
	var lift := Vector2(0, -HEIGHT)
	var top := base + Vector2(0, -half.y)
	var right := base + Vector2(half.x, 0)
	var bottom := base + Vector2(0, half.y)
	var left := base + Vector2(-half.x, 0)
	canvas.draw_colored_polygon(
		PackedVector2Array([left + lift, bottom + lift, bottom, left]), color.darkened(0.2)
	)
	canvas.draw_colored_polygon(
		PackedVector2Array([bottom + lift, right + lift, right, bottom]), color.darkened(0.4)
	)
	canvas.draw_colored_polygon(
		PackedVector2Array([top + lift, right + lift, bottom + lift, left + lift]), color
	)
