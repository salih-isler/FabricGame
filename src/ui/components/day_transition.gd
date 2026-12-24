class_name DayTransition
extends Control
## Yeni gün başlarken ekranın ortasında "Gün N" yazısı belirir ve kaybolur. Dokunmayı engellemez.

var _time: TimeSystem

@onready var _label: Label = $Label


func _ready() -> void:
	modulate.a = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind(time: TimeSystem) -> void:
	_time = time
	time.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(phase: TimeSystem.Phase) -> void:
	if phase == TimeSystem.Phase.MORNING:
		play("%d. gün" % _time.day)


func play(text: String) -> void:
	_label.text = text
	show()
	_label.pivot_offset = _label.size / 2.0
	_label.scale = Vector2.ONE * 0.85
	var tween := create_tween()
	tween.set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.35)
	tween.tween_property(_label, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)
	tween.chain().tween_interval(0.8)
	tween.chain().tween_property(self, "modulate:a", 0.0, 0.5)
