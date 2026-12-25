class_name FinishedPile
extends Node2D
## Biten ürünlerin bırakıldığı yığın: en fazla birkaç küp üst üste ve toplam sayı.

const MAX_VISIBLE_ITEMS := 8
## Bir kattaki ürün yerleşimi (2x2, izometrik); katlar üst üste biner.
const LAYER_OFFSETS: Array[Vector2] = [
	Vector2(0, -8), Vector2(-15, 0), Vector2(15, 0), Vector2(0, 8)
]
const LAYER_HEIGHT := 13.0
const PALLET_HEIGHT := 3.0
## Hurda kasasının içindeki parçaların yüksekliği.
const REJECT_BASE := 14.0

## Hatalı ürün kutusu mu (kırmızı kasa, kırmızımsı ürünler)?
@export var reject := false

var count := 0

@onready var _count_label: Label = $CountLabel


func _ready() -> void:
	set_count(0)


func set_count(value: int) -> void:
	if value > count and is_inside_tree():
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector2(1.12, 0.9), 0.07)
		tween.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_OUT
		)
	count = value
	_count_label.text = str(count)
	_count_label.visible = count > 0
	queue_redraw()


func drop_point() -> Vector2:
	return global_position + _slot(mini(count, MAX_VISIBLE_ITEMS - 1)) * global_scale.y


func _slot(index: int) -> Vector2:
	@warning_ignore("integer_division")
	var layer := index / LAYER_OFFSETS.size()
	return LAYER_OFFSETS[index % LAYER_OFFSETS.size()] + Vector2(0, -LAYER_HEIGHT * layer)


func _draw() -> void:
	SpriteBank.draw(self, "prop_reject_bin" if reject else "prop_pallet", Vector2.ZERO)
	for i in mini(count, MAX_VISIBLE_ITEMS):
		if reject:
			var at := Vector2(0, -REJECT_BASE) + _slot(i) * 0.5
			SpriteBank.draw(self, "product_planks", at, ProductItem.DEFECT_COLOR, 0.8)
		else:
			ProductItem.draw_item_cube(self, Vector2(0, -PALLET_HEIGHT) + _slot(i))
