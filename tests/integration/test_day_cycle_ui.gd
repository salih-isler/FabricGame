extends GutTest
## HUD ve gün sonu ekranının TimeSystem ile birlikte çalıştığını doğrular.

const HUD_SCENE := preload("res://src/ui/hud/hud.tscn")
const DAY_END_SCENE := preload("res://src/ui/screens/day_end/day_end_screen.tscn")
const EARLY_CALENDAR := preload("res://tests/fixtures/early_calendar.gd")

var _session: GameSession
var _hud: Hud
var _day_end: DayEndScreen


func before_each() -> void:
	var data: GameData = EARLY_CALENDAR.load_data()
	# Kart akışı da denensin diye hikaye açık.
	data.config.story_enabled = true
	_session = GameSession.new(1, data)
	_hud = HUD_SCENE.instantiate()
	_day_end = DAY_END_SCENE.instantiate()
	add_child_autofree(_hud)
	add_child_autofree(_day_end)
	_hud.bind(_session)
	_day_end.bind(_session)


func test_hud_shows_initial_state() -> void:
	assert_eq(_hud.get_node("%DayValue").text, "1")
	assert_eq(_hud.get_node("%ClockLabel").text, "08:00")
	assert_true(_hud.get_node("%StartDayButton").visible)
	assert_false(UiAnim.is_shown(_day_end))


func test_start_button_blocked_until_story_card_resolved() -> void:
	assert_true(_session.story.has_pending(), "1. gün tanıtım kartı bekliyor")
	assert_true(_hud.get_node("%StartDayButton").disabled)
	_hud.get_node("%StartDayButton").pressed.emit()
	assert_eq(_session.time.phase, TimeSystem.Phase.MORNING)


func test_start_button_starts_workday() -> void:
	_session.choose(0)
	assert_false(_hud.get_node("%StartDayButton").disabled)
	_hud.get_node("%StartDayButton").pressed.emit()
	assert_eq(_session.time.phase, TimeSystem.Phase.WORKDAY)
	assert_false(_hud.get_node("%StartDayButton").visible)


func test_clock_label_follows_time() -> void:
	_session.time.start_workday()
	for i in 75:
		_session.tick_minute()
	assert_eq(_hud.get_node("%ClockLabel").text, "09:15")


func test_speed_buttons_change_speed() -> void:
	_hud.get_node("%Speed4Button").pressed.emit()
	assert_eq(_session.time.speed, 4)
	_hud.get_node("%PauseButton").pressed.emit()
	assert_eq(_session.time.speed, 0)


func test_full_day_cycle() -> void:
	_session.choose(0)
	var time := _session.time
	time.start_workday()
	for i in time.work_end - time.work_start:
		_session.tick_minute()
	assert_true(_day_end.visible, "Gün sonu ekranı açılmalı")
	assert_eq(_day_end.get_node("%Title").text, "1. gün bitti")

	_day_end.get_node("%NextDayButton").pressed.emit()
	assert_false(UiAnim.is_shown(_day_end))
	assert_eq(time.day, 2)
	assert_eq(_hud.get_node("%DayValue").text, "2")
	assert_eq(_hud.get_node("%ClockLabel").text, "08:00")
	assert_true(_hud.get_node("%StartDayButton").visible)


func test_day_end_hides_when_morning_comes_any_way() -> void:
	_session.choose(0)
	_session.time.start_workday()
	while _session.time.phase == TimeSystem.Phase.WORKDAY:
		_session.tick_minute()
	assert_true(_day_end.visible)
	_session.advance_day()
	assert_false(UiAnim.is_shown(_day_end))
