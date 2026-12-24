class_name Portrait
extends Control
## Geçici portre: renkli daire içinde konuşanın baş harfleri (gerçek çizimler görev 5.2'de).

var color := Color(0.45, 0.4, 0.35)
var initials := ""


func _init() -> void:
	custom_minimum_size = Vector2(72, 72)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_speaker(speaker: String, p_color: Color) -> void:
	color = p_color
	var parts := speaker.split(" ", false)
	initials = ""
	for part in parts.slice(0, 2):
		initials += part.substr(0, 1).to_upper()
	queue_redraw()


func _draw() -> void:
	var radius := minf(size.x, size.y) / 2.0
	var center := size / 2.0
	draw_circle(center, radius, color.darkened(0.35))
	draw_circle(center, radius - 3.0, color)
	var font := get_theme_default_font()
	var font_size := int(radius * 0.8)
	var text_size := font.get_string_size(initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := center + Vector2(-text_size.x / 2.0, font_size * 0.35)
	draw_string(font, pos, initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
