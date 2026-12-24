class_name ProductItem
extends Node2D
## Bir istasyondan diğerine taşınan ürünün geçici görüntüsü. Ürün biliniyorsa o aşamadaki biçimi
## (tahta demeti ya da ürünün kendisi) çizilir; bilinmiyorsa küçük ahşap küp.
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
var product_id: StringName = &""
var form := ProductShapes.Form.PLANKS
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


## İşin o anki görünümünü alır (biçim ve renk).
func show_job(job: ProductionJob) -> void:
	var look := ProductShapes.look_for(job)
	product_id = job.product.id
	form = look[0]
	color = look[1]
	queue_redraw()


func _draw() -> void:
	if product_id == &"":
		draw_item_cube(self, Vector2.ZERO, color)
	else:
		ProductShapes.draw(self, Vector2.ZERO, product_id, form, color)


## Küpü verilen düğüme çizer; biten ürün yığını (paketlenmiş koliler) da aynı görünümü kullanır.
static func draw_item_cube(canvas: CanvasItem, base: Vector2, color: Color = COLOR) -> void:
	ProductShapes.box(canvas, base, SIZE, HEIGHT, color)
