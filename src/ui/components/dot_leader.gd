class_name DotLeader
extends Control
## Fiş satırında yazıyla tutarı birbirine bağlayan noktalar.

const GAP := 6.0


func _init() -> void:
	custom_minimum_size = Vector2(24, 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var y := size.y - 7.0
	for index in int(size.x / GAP):
		draw_rect(Rect2(index * GAP + 2.0, y, 2.0, 2.0), UiPalette.RULE)
