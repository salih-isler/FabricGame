class_name DayTransition
extends Control
## Yeni gün başlarken ekranın ortasında takvim yaprağı belirir ve kopup düşer. Dokunmayı
## engellemez.

var _time: TimeSystem

@onready var _leaf: PanelContainer = %Leaf
@onready var _label: Label = %Label
@onready var _number: Label = %Number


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
	_number.text = str(text.to_int())
	show()
	_leaf.pivot_offset = Vector2(_leaf.size.x / 2.0, 0.0)
	_leaf.scale = Vector2.ONE * 0.85
	_leaf.rotation_degrees = 0.0
	var tween := create_tween()
	tween.set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.3)
	tween.tween_property(_leaf, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	tween.chain().tween_interval(0.8)
	tween.chain().tween_property(self, "modulate:a", 0.0, 0.45)
	tween.tween_property(_leaf, "rotation_degrees", 14.0, 0.45).set_ease(Tween.EASE_IN)
