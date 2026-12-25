class_name FloatText
extends Node2D
## Yükselip solarak kaybolan kısa yazı (satışta "+₺1.500" gibi). Kendini siler.

const RISE := 46.0
const SECONDS := 1.4
const FONT_SIZE := 20

var text := ""
var color := Color(0.55, 0.95, 0.5)


static func spawn(parent: Node, at: Vector2, p_text: String, p_color: Color) -> FloatText:
	var label := FloatText.new()
	label.text = p_text
	label.color = p_color
	label.position = at
	label.z_index = 50
	parent.add_child(label)
	return label


func _ready() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - RISE, SECONDS).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, SECONDS * 0.5).set_delay(SECONDS * 0.5)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var at := Vector2(-width / 2.0, 0)
	draw_string_outline(
		font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 4, Color(0, 0, 0, 0.7)
	)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
