class_name ProductItem
extends Node2D
## Bir istasyondan diğerine taşınan ürünün geçici görüntüsü: küçük ahşap renkli küp.
## Hedefe vardığında kendini siler.

signal arrived

const SIZE := Vector2(26, 13)
const HEIGHT := 14.0
const COLOR := Color(0.87, 0.72, 0.5)
const DEFECT_COLOR := Color(0.75, 0.42, 0.35)

## Taşıma hızı (piksel/sn) ve süre sınırları; yalnızca görseldir, oyun hızından bağımsızdır.
@export var travel_speed: float = 380.0
@export var min_seconds: float = 0.3
@export var max_seconds: float = 0.8
## Yayın tepe yüksekliği, mesafeye göre.
@export var arc_ratio: float = 0.25

var color := COLOR
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _control := Vector2.ZERO


func travel(from: Vector2, to: Vector2) -> void:
	_from = from
	_to = to
	var distance := from.distance_to(to)
	_control = from.lerp(to, 0.5) + Vector2(0, -maxf(24.0, distance * arc_ratio))
	global_position = from
	var seconds := clampf(distance / travel_speed, min_seconds, max_seconds)
	var tween := create_tween()
	tween.tween_method(_fly, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_IN_OUT
	)
	# Yere konarken hafif ezilip toparlanma.
	tween.tween_property(self, "scale", Vector2(1.25, 0.75), 0.06)
	tween.tween_property(self, "scale", Vector2.ONE, 0.1)
	tween.tween_callback(_on_arrived)


## Karesel Bezier eğrisi üzerinde t (0–1) konumu.
func _fly(t: float) -> void:
	var a := _from.lerp(_control, t)
	var b := _control.lerp(_to, t)
	global_position = a.lerp(b, t)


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
