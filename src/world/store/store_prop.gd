class_name StoreProp
extends Node2D
## Mağaza eşyası: ürün rafı (üstünde ve önünde o ürünün stoktaki adetleri görünür) ya da kasa
## tezgahı. Atölyenin sıralı nesne katmanında durur ki müşteriler önünden/arkasından geçebilsin.

enum Kind { SHELF, COUNTER }

const SHELF_COLOR := Color(0.55, 0.4, 0.26)
const COUNTER_COLOR := Color(0.45, 0.32, 0.22)
const REGISTER_COLOR := Color(0.25, 0.27, 0.3)
const HALF := Vector2(26, 13)
const SHELF_HEIGHT := 38.0
const COUNTER_HEIGHT := 22.0
## Rafta en fazla bu kadar ürün çizilir (sayı ayrıca yazılır).
const MAX_DRAWN := 3
const ITEM_SCALE := 0.55

var kind := Kind.SHELF
var product_id: StringName = &""
var count := 0:
	set(value):
		count = value
		queue_redraw()


func _draw() -> void:
	if kind == Kind.COUNTER:
		IsoDraw.box(self, Vector2.ZERO, HALF, COUNTER_HEIGHT, COUNTER_COLOR)
		IsoDraw.box(self, Vector2(6, -COUNTER_HEIGHT - 2), Vector2(8, 4), 9.0, REGISTER_COLOR)
		return
	IsoDraw.box(self, Vector2.ZERO, HALF, SHELF_HEIGHT, SHELF_COLOR)
	if product_id == &"":
		return
	for i in mini(count, MAX_DRAWN):
		var base := Vector2(-12 + i * 12, -SHELF_HEIGHT - 2 + i * 3)
		draw_set_transform(base, 0.0, Vector2.ONE * ITEM_SCALE)
		ProductShapes.draw(
			self, Vector2.ZERO, product_id, ProductShapes.Form.SHAPE, ProductShapes.VARNISH
		)
	draw_set_transform(Vector2.ZERO)
	var font := ThemeDB.fallback_font
	var label := "%d" % count
	var at := Vector2(HALF.x * 0.3, 2)
	draw_string_outline(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Color(0, 0, 0, 0.6))
	draw_string(
		font,
		at,
		label,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		Color.WHITE if count > 0 else Color(1, 0.5, 0.45)
	)
