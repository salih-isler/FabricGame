class_name DayEndScreen
extends Control
## Gün sonu ekranı. Mesai bitince açılır, "Sonraki gün" ile ertesi sabaha geçer.
## İlerideki görevlerde gelir, gider ve hatalı ürün özeti buraya eklenecek.

var _session: GameSession

@onready var _day_value: Label = %DayValue
@onready var _next_day_button: Button = %NextDayButton


func _ready() -> void:
	_next_day_button.pressed.connect(_on_next_day_button_pressed)


func bind(session: GameSession) -> void:
	_session = session
	_session.time.day_ended.connect(_on_day_ended)
	visible = _session.time.phase == TimeSystem.Phase.DAY_END


func _on_day_ended(day: int) -> void:
	_day_value.text = str(day)
	show()


func _on_next_day_button_pressed() -> void:
	hide()
	_session.time.next_day()
