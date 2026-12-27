class_name ReceiptPaper
extends PanelContainer
## Yazarkasa fişi: üstü ve altı yırtılmış beyaz kağıt. İçeriği kenar boşluklarıyla sarar.

const TOOTH := 10.0
const SHADOW := Color(0.04, 0.09, 0.13, 0.35)


func _draw() -> void:
	var paper := _outline()
	var shadow := PackedVector2Array()
	for point in paper:
		shadow.append(point + Vector2(0, 7))
	draw_colored_polygon(shadow, SHADOW)
	draw_colored_polygon(paper, UiPalette.SLIP)


func _outline() -> PackedVector2Array:
	var teeth := maxi(4, roundi(size.x / TOOTH))
	var points := PackedVector2Array()
	for index in teeth + 1:
		var y := 0.0 if index % 2 == 1 else TOOTH * 0.6
		points.append(Vector2(size.x * index / teeth, y))
	for index in range(teeth, -1, -1):
		var y := size.y if index % 2 == 1 else size.y - TOOTH * 0.6
		points.append(Vector2(size.x * index / teeth, y))
	return points
