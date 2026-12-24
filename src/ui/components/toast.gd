class_name Toast
extends PanelContainer
## Kısa bildirim: ekranın ortasında belirir, birkaç saniye kalır, yumuşakça kaybolur.

const SHOW_SECONDS := 2.2
const FADE_SECONDS := 0.25

var _tween: Tween

@onready var _label: Label = $Label


func _ready() -> void:
	modulate.a = 0.0
	hide()


func show_message(text: String) -> void:
	_label.text = text
	show()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS)
	_tween.tween_interval(SHOW_SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(hide)
