class_name FinishedPile
extends Node2D
## Biten ürünlerin bırakıldığı yığın: en fazla birkaç küp üst üste ve toplam sayı.

const MAX_VISIBLE_ITEMS := 6
const STACK_STEP := 12.0
## Boşken de görünen palet (izometrik elmas).
const PALLET_SIZE := Vector2(76, 38)
const PALLET_COLOR := Color(0.45, 0.33, 0.2)
const CRATE_COLOR := Color(0.55, 0.2, 0.18)

## Hatalı ürün kutusu mu (kırmızı kasa, kırmızımsı ürünler)?
@export var reject := false

var count := 0

@onready var _count_label: Label = $CountLabel


func _ready() -> void:
	set_count(0)


func set_count(value: int) -> void:
	count = value
	_count_label.text = str(count)
	_count_label.visible = count > 0
	queue_redraw()


func drop_point() -> Vector2:
	return global_position + Vector2(0, -STACK_STEP * mini(count, MAX_VISIBLE_ITEMS))


func _draw() -> void:
	var half := PALLET_SIZE / 2.0
	var pallet := PackedVector2Array(
		[Vector2(0, -half.y), Vector2(half.x, 0), Vector2(0, half.y), Vector2(-half.x, 0)]
	)
	if reject:
		IsoDraw.box(self, Vector2.ZERO, PALLET_SIZE / 2.0, 18.0, CRATE_COLOR)
	else:
		draw_colored_polygon(pallet, PALLET_COLOR)
	var item_color := ProductItem.DEFECT_COLOR if reject else ProductItem.COLOR
	var floor_offset := Vector2(0, -18.0) if reject else Vector2.ZERO
	for i in mini(count, MAX_VISIBLE_ITEMS):
		ProductItem.draw_item_cube(self, floor_offset + Vector2(0, -STACK_STEP * i), item_color)
