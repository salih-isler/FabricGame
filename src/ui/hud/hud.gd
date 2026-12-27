class_name Hud
extends MarginContainer
## Üst çubuk: takvim yaprağı, saat, kasa, pencere düğmeleri, hız ve "Günü başlat"; altında günün
## ilerleyişini gösteren çelik metre. Hesap yapmaz.

signal shop_requested
signal people_requested
signal world_requested
signal bank_requested
signal settings_requested

var _session: GameSession
var _speed_buttons: Dictionary[int, Button] = {}
var _money_target := 0
var _money_shown := 0
var _money_tween: Tween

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
	%PeopleButton.pressed.connect(people_requested.emit)
	%WorldButton.pressed.connect(world_requested.emit)
	%BankButton.pressed.connect(bank_requested.emit)
	%SettingsButton.pressed.connect(settings_requested.emit)
	for button: Button in [
		%ShopButton,
		%PeopleButton,
		%WorldButton,
		%BankButton,
		_start_day_button,
		%PauseButton,
		%Speed1Button,
		%Speed2Button,
		%Speed4Button,
	]:
		button.pressed.connect(UiAnim.bounce.bind(button))


func bind(session: GameSession) -> void:
	_session = session
	_money_target = session.economy.money
	_money_shown = _money_target
	var time := session.time
	(%Tape as DayTape).bind(time)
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
	_update_money(_session.economy.money)
	_start_day_button.visible = time.phase == TimeSystem.Phase.MORNING
	_start_day_button.disabled = not _session.can_start_day()
	if _speed_buttons.has(time.speed):
		_speed_buttons[time.speed].set_pressed_no_signal(true)


## Kasa yeni değere sayarak gider; artınca yeşil, azalınca kırmızı yanıp söner.
func _update_money(money: int) -> void:
	if money == _money_target:
		_money_label.text = UiFormat.money(_money_shown)
		return
	var flash := Color(0.55, 1.0, 0.55) if money > _money_target else Color(1.0, 0.55, 0.45)
	_money_target = money
	if _money_tween != null and _money_tween.is_valid():
		_money_tween.kill()
	_money_tween = UiAnim.count(self, _money_shown, money, 0.6, _set_money_shown)
	_money_label.modulate = flash
	create_tween().tween_property(_money_label, "modulate", Color.WHITE, 0.6)


func _set_money_shown(value: int) -> void:
	_money_shown = value
	_money_label.text = UiFormat.money(value)


func _on_time_changed() -> void:
	_refresh()


func _on_speed_button_pressed(speed: int) -> void:
	_session.time.set_speed(speed)


func _on_start_day_button_pressed() -> void:
	_session.start_day()
