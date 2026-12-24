class_name Hud
extends MarginContainer
## Üst çubuk: gün, saat, kasa, mağaza, hız düğmeleri ve "Günü başlat". Hesap yapmaz.

signal shop_requested

var _session: GameSession
var _speed_buttons: Dictionary[int, Button] = {}

@onready var _day_value: Label = %DayValue
@onready var _clock_label: Label = %ClockLabel
@onready var _money_label: Label = %MoneyLabel
@onready var _start_day_button: Button = %StartDayButton


func _ready() -> void:
	_speed_buttons = {0: %PauseButton, 1: %Speed1Button, 2: %Speed2Button, 4: %Speed4Button}
	for speed in _speed_buttons:
		_speed_buttons[speed].pressed.connect(_on_speed_button_pressed.bind(speed))
	_start_day_button.pressed.connect(_on_start_day_button_pressed)
	%ShopButton.pressed.connect(shop_requested.emit)


func bind(session: GameSession) -> void:
	_session = session
	var time := session.time
	time.minute_passed.connect(_on_time_changed.unbind(1))
	time.phase_changed.connect(_on_time_changed.unbind(1))
	time.speed_changed.connect(_on_time_changed.unbind(1))
	session.economy.money_changed.connect(_on_time_changed.unbind(1))
	session.story.event_queued.connect(_on_time_changed.unbind(1))
	session.story.event_resolved.connect(_on_time_changed.unbind(2))
	_refresh()


func _refresh() -> void:
	var time := _session.time
	_day_value.text = str(time.day)
	_clock_label.text = TimeSystem.format_clock(time.minute_of_day)
	_money_label.text = UiFormat.money(_session.economy.money)
	_start_day_button.visible = time.phase == TimeSystem.Phase.MORNING
	_start_day_button.disabled = not _session.can_start_day()
	if _speed_buttons.has(time.speed):
		_speed_buttons[time.speed].set_pressed_no_signal(true)


func _on_time_changed() -> void:
	_refresh()


func _on_speed_button_pressed(speed: int) -> void:
	_session.time.set_speed(speed)


func _on_start_day_button_pressed() -> void:
	_session.start_day()
