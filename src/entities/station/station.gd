@tool
class_name Station
extends Node2D
## Bir üretim istasyonunun görüntüsü: geçici olarak kodla çizilen izometrik kutu, adı,
## mevcut işin ilerleme çubuğu ve kuyrukta bekleyen iş sayısı.
## Konumu hücre merkezidir; kutu oradan yukarı doğru çizilir.

const PROGRESS_BAR_SIZE := Vector2(64, 7)
const PROGRESS_BAR_GAP := 10.0
const PROGRESS_BACK_COLOR := Color(0, 0, 0, 0.55)
const PROGRESS_FILL_COLOR := Color(0.35, 0.85, 0.4)

## Kutunun hücreye göre taban oranı (1 = hücreyi tam kaplar).
@export_range(0.3, 1.0) var footprint: float = 0.8:
	set(value):
		footprint = value
		queue_redraw()
@export var box_height: float = 40.0:
	set(value):
		box_height = value
		queue_redraw()
@export var color: Color = Color.GRAY:
	set(value):
		color = value
		queue_redraw()
@export var tile_size: Vector2 = Vector2(128, 64):
	set(value):
		tile_size = value
		queue_redraw()

var station_id: StringName
var cell: Vector2i
var progress: float = 0.0
var busy := false
var queue_count := 0

@onready var _name_label: Label = $NameLabel
@onready var _queue_label: Label = $QueueLabel


func setup(definition: StationDef, p_cell: Vector2i, world_position: Vector2) -> void:
	station_id = definition.id
	cell = p_cell
	position = world_position
	color = definition.color
	name = String(definition.id).to_pascal_case()
	_name_label.text = definition.display_name
	set_queue_count(0)


func set_progress(ratio: float, is_busy: bool) -> void:
	progress = clampf(ratio, 0.0, 1.0)
	busy = is_busy
	queue_redraw()


func set_queue_count(count: int) -> void:
	queue_count = count
	_queue_label.text = "+%d" % count
	_queue_label.visible = count > 0


## Kutunun üst yüzünün ortası; ürün görselleri buraya gelip gider.
func top_point() -> Vector2:
	return global_position + Vector2(0, -box_height)


func _draw() -> void:
	var half := tile_size * footprint / 2.0
	var lift := Vector2(0, -box_height)
	var top := Vector2(0, -half.y)
	var right := Vector2(half.x, 0)
	var bottom := Vector2(0, half.y)
	var left := Vector2(-half.x, 0)
	# Sol ve sağ yüzler koyulaştırılır; böylece ışık üstten ve soldan geliyormuş gibi görünür.
	draw_colored_polygon(
		PackedVector2Array([left + lift, bottom + lift, bottom, left]), color.darkened(0.25)
	)
	draw_colored_polygon(
		PackedVector2Array([bottom + lift, right + lift, right, bottom]), color.darkened(0.45)
	)
	var top_face := PackedVector2Array([top + lift, right + lift, bottom + lift, left + lift])
	draw_colored_polygon(top_face, color)
	top_face.append(top + lift)
	draw_polyline(top_face, color.darkened(0.6), 1.5)
	if busy:
		_draw_progress_bar(top + lift)


func _draw_progress_bar(anchor: Vector2) -> void:
	var origin := anchor + Vector2(-PROGRESS_BAR_SIZE.x / 2.0, -PROGRESS_BAR_GAP)
	draw_rect(Rect2(origin, PROGRESS_BAR_SIZE), PROGRESS_BACK_COLOR)
	var fill := Vector2(PROGRESS_BAR_SIZE.x * progress, PROGRESS_BAR_SIZE.y)
	draw_rect(Rect2(origin, fill), PROGRESS_FILL_COLOR)
