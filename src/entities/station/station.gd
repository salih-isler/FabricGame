@tool
class_name Station
extends Node2D
## Bir üretim istasyonunun görüntüsü: geçici olarak kodla çizilen izometrik kutu ve adı.
## Konumu hücre merkezidir; kutu oradan yukarı doğru çizilir.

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

@onready var _name_label: Label = $NameLabel


func setup(definition: StationDef, p_cell: Vector2i, world_position: Vector2) -> void:
	station_id = definition.id
	cell = p_cell
	position = world_position
	color = definition.color
	name = String(definition.id).to_pascal_case()
	_name_label.text = definition.display_name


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
