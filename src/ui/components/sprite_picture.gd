class_name SpritePicture
extends Control
## Atölyedeki görsellerden küçük resim: ürün, makine ya da eşya. Kutusuna sığdırıp ortalar.

## Birden çok parçalı resimler: [görsel, konum].
const SETS: Dictionary[StringName, Array] = {
	&"dining_set":
	[
		["product_chair", Vector2(-20, -16)],
		["product_table", Vector2.ZERO],
		["product_chair", Vector2(20, 14)],
	],
	&"bedroom_set": [["product_wardrobe", Vector2(-14, -6)], ["product_tv_unit", Vector2(16, 14)]],
}
const CNC_PARTS := [
	["station_cnc", Vector2.ZERO],
	["station_cnc_bridge", Vector2.ZERO],
	["station_cnc_head", Vector2.ZERO],
	["station_cnc_front", Vector2.ZERO],
]

var _parts: Array = []
var _tint := Color.WHITE


func _init(side := Vector2(56, 56)) -> void:
	# Sahnede boyut verildiyse o kalır.
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = side
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func of_product(product_id: StringName, side := Vector2(56, 56)) -> SpritePicture:
	var picture := SpritePicture.new(side)
	picture.show_product(product_id)
	return picture


static func of_machine(visual: StringName, side := Vector2(110, 84)) -> SpritePicture:
	var picture := SpritePicture.new(side)
	picture.show_machine(visual)
	return picture


static func of_prop(sprite: String, side := Vector2(110, 84)) -> SpritePicture:
	var picture := SpritePicture.new(side)
	picture.show_parts([[sprite, Vector2.ZERO]])
	return picture


func show_product(product_id: StringName) -> void:
	var single := [[ProductShapes.sprite_name(product_id), Vector2.ZERO]]
	var upholstered := product_id in ProductShapes.UPHOLSTERED
	show_parts(
		SETS.get(product_id, single), ProductShapes.FABRIC if upholstered else ProductShapes.WOOD
	)


func show_machine(visual: StringName) -> void:
	var sprite := "station_" + String(Station.SPRITES.get(visual, "assembly"))
	var parts := [[sprite, Vector2.ZERO]]
	if SpriteManifest.OFFSETS.has(sprite + "_front"):
		parts.append([sprite + "_front", Vector2.ZERO])
	show_parts(CNC_PARTS if visual == &"cnc" else parts)


func show_parts(parts: Array, tint := Color.WHITE) -> void:
	_parts = parts
	_tint = tint
	queue_redraw()


func _draw() -> void:
	if _parts.is_empty():
		return
	var area := _part_rect(_parts[0])
	for part: Array in _parts:
		area = area.merge(_part_rect(part))
	var zoom := minf(size.x / area.size.x, size.y / area.size.y)
	var origin := size / 2.0 - area.get_center() * zoom
	for part: Array in _parts:
		SpriteBank.draw(self, part[0], origin + part[1] * zoom, _tint, zoom)


static func _part_rect(part: Array) -> Rect2:
	var image := SpriteBank.texture(part[0])
	var offset: Vector2 = SpriteManifest.OFFSETS[part[0]]
	return Rect2(part[1] + offset, image.get_size() * SpriteBank.PIXEL_SCALE)
