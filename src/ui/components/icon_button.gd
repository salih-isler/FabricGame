class_name IconButton
extends Button
## Geniş düğme: ikon kenarda değil, ortadaki yazının hemen solunda durur.

const GAP := 9.0
const GLYPH_SIZE := 22.0

@export var glyph: Texture2D:
	set(value):
		glyph = value
		queue_redraw()


func _draw() -> void:
	if glyph == null:
		return
	var font := get_theme_font("font")
	var width := (
		font
		. get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size"))
		. x
	)
	var box := get_theme_stylebox("pressed" if is_pressed() else "normal")
	var top := box.get_margin(SIDE_TOP)
	var middle := top + (size.y - top - box.get_margin(SIDE_BOTTOM)) / 2.0
	var at := Vector2((size.x - width) / 2.0 - GAP - GLYPH_SIZE, middle - GLYPH_SIZE / 2.0)
	var state := "font_disabled_color" if disabled else "font_color"
	draw_texture_rect(
		glyph, Rect2(at, Vector2(GLYPH_SIZE, GLYPH_SIZE)), false, get_theme_color(state)
	)
