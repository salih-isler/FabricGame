extends GutTest

var _clock: GameClock
var _session: GameSession


func before_each() -> void:
	_session = GameSession.new(1)
	_clock = GameClock.new()
	_clock.seconds_per_game_minute = 0.5
	_clock.session = _session
	add_child_autofree(_clock)
	_clock.set_process(false)


func test_no_ticks_before_workday() -> void:
	assert_eq(_clock.advance(10.0), 0)
	assert_eq(_session.time.minute_of_day, _session.time.work_start)


func test_ticks_match_elapsed_time() -> void:
	_session.time.start_workday()
	assert_eq(_clock.advance(1.0), 2)
	assert_eq(_clock.advance(0.25), 0)
	assert_eq(_clock.advance(0.25), 1, "Artan süre birikmeli")


func test_speed_multiplies_ticks() -> void:
	_session.time.start_workday()
	_session.time.set_speed(4)
	assert_eq(_clock.advance(1.0), 8)


func test_pause_stops_ticks() -> void:
	_session.time.start_workday()
	_session.time.set_speed(0)
	assert_eq(_clock.advance(5.0), 0)


func test_ticks_capped_per_frame() -> void:
	_session.time.start_workday()
	_clock.max_minutes_per_frame = 5
	assert_eq(_clock.advance(100.0), 5)


func test_stops_at_day_end() -> void:
	var time := _session.time
	time.start_workday()
	_clock.max_minutes_per_frame = 10000
	var ticks := _clock.advance(10000.0)
	assert_eq(ticks, time.work_end - time.work_start)
	assert_eq(time.phase, TimeSystem.Phase.DAY_END)
