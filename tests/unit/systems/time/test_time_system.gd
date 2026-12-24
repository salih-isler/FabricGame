extends GutTest

const WORK_START := 8 * 60
const WORK_END := 18 * 60
const HALF_DAY_MINUTES := 300

var _time: TimeSystem


func before_each() -> void:
	_time = TimeSystem.new(WORK_START, WORK_END)


func test_starts_on_day_one_morning() -> void:
	assert_eq(_time.day, 1)
	assert_eq(_time.phase, TimeSystem.Phase.MORNING)
	assert_eq(_time.minute_of_day, WORK_START)
	assert_false(_time.is_running())


func test_clock_does_not_move_before_workday() -> void:
	assert_false(_time.advance_minute())
	assert_eq(_time.minute_of_day, WORK_START)


func test_start_workday_only_from_morning() -> void:
	watch_signals(_time)
	assert_true(_time.start_workday())
	assert_signal_emitted_with_parameters(_time, "day_started", [1])
	assert_false(_time.start_workday(), "İkinci kez başlatılamamalı")


func test_advance_minute_during_workday() -> void:
	_time.start_workday()
	watch_signals(_time)
	assert_true(_time.advance_minute())
	assert_eq(_time.minute_of_day, WORK_START + 1)
	assert_signal_emitted_with_parameters(_time, "minute_passed", [WORK_START + 1])


func test_workday_ends_at_work_end() -> void:
	_time.start_workday()
	watch_signals(_time)
	for i in WORK_END - WORK_START:
		_time.advance_minute()
	assert_eq(_time.phase, TimeSystem.Phase.DAY_END)
	assert_signal_emitted_with_parameters(_time, "day_ended", [1])
	assert_false(_time.advance_minute(), "Gün sonunda saat durmalı")


func test_next_day_resets_clock() -> void:
	_time.start_workday()
	for i in WORK_END - WORK_START:
		_time.advance_minute()
	assert_true(_time.next_day())
	assert_eq(_time.day, 2)
	assert_eq(_time.minute_of_day, WORK_START)
	assert_eq(_time.phase, TimeSystem.Phase.MORNING)


func test_next_day_only_from_day_end() -> void:
	assert_false(_time.next_day())
	_time.start_workday()
	assert_false(_time.next_day())


func test_set_speed_accepts_allowed_values() -> void:
	watch_signals(_time)
	for speed in [0, 2, 4, 1]:
		assert_true(_time.set_speed(speed))
		assert_eq(_time.speed, speed)
	assert_signal_emit_count(_time, "speed_changed", 4)


func test_set_speed_rejects_other_values() -> void:
	assert_false(_time.set_speed(3))
	assert_push_error("Geçersiz oyun hızı")
	assert_eq(_time.speed, 1)


func test_pause_stops_running() -> void:
	_time.start_workday()
	assert_true(_time.is_running())
	_time.set_speed(0)
	assert_false(_time.is_running())


func test_workday_progress() -> void:
	assert_eq(_time.workday_progress(), 0.0)
	_time.start_workday()
	for i in HALF_DAY_MINUTES:
		_time.advance_minute()
	assert_almost_eq(_time.workday_progress(), 0.5, 0.001)


func test_format_clock() -> void:
	assert_eq(TimeSystem.format_clock(8 * 60), "08:00")
	assert_eq(TimeSystem.format_clock(13 * 60 + 5), "13:05")
	assert_eq(TimeSystem.format_clock(24 * 60 + 30), "00:30")
