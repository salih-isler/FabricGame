extends GutTest

var _data: GameData
var _workers: WorkerSystem
var _stations: Array[StringName] = [&"cutting", &"sanding", &"assembly", &"painting"]


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	# Hız testleri yorgunluk ve moralden bağımsız olsun.
	_data.config.fatigue_per_minute = 0.0
	_data.config.morale_speed_effect = 0.0
	_workers = WorkerSystem.new(_data, _stations)


func test_all_workers_start_unassigned() -> void:
	assert_eq(_workers.workers.size(), 4)
	for worker in _workers.worker_list():
		assert_false(worker.is_assigned())


func test_assign_sets_station_and_emits() -> void:
	watch_signals(_workers)
	assert_true(_workers.assign(&"emre", &"cutting"))
	assert_eq(_workers.workers[&"emre"].station_id, &"cutting")
	assert_eq(_workers.worker_at(&"cutting").id(), &"emre")
	assert_signal_emitted_with_parameters(
		_workers, "assignment_changed", [&"emre", &"cutting", &""]
	)


func test_assign_to_occupied_station_frees_occupant() -> void:
	_workers.assign(&"emre", &"cutting")
	_workers.assign(&"fatma", &"cutting")
	assert_eq(_workers.worker_at(&"cutting").id(), &"fatma")
	assert_false(_workers.workers[&"emre"].is_assigned())


func test_moving_worker_frees_old_station() -> void:
	_workers.assign(&"emre", &"cutting")
	_workers.assign(&"emre", &"painting")
	assert_null(_workers.worker_at(&"cutting"))
	assert_eq(_workers.worker_at(&"painting").id(), &"emre")


func test_assign_rejects_unknown() -> void:
	assert_false(_workers.assign(&"nobody", &"cutting"))
	assert_false(_workers.assign(&"emre", &"welding"))


func test_unassign() -> void:
	_workers.assign(&"emre", &"cutting")
	_workers.unassign(&"emre")
	assert_null(_workers.worker_at(&"cutting"))


func test_station_rate_zero_without_worker() -> void:
	assert_eq(_workers.station_rate(&"cutting"), 0.0)


func test_faster_worker_has_higher_rate() -> void:
	_workers.assign(&"emre", &"cutting")
	_workers.assign(&"hasan_usta", &"sanding")
	assert_gt(_workers.station_rate(&"cutting"), _workers.station_rate(&"sanding"))


func test_speed_multiplier_formula() -> void:
	# Hız 50 = reçete süresi (1.0); Emre 90 → 1.4; Hasan 35 → 0.85.
	assert_almost_eq(_workers.speed_multiplier(_workers.workers[&"emre"]), 1.4, 0.0001)
	assert_almost_eq(_workers.speed_multiplier(_workers.workers[&"hasan_usta"]), 0.85, 0.0001)


func test_production_time_depends_on_worker() -> void:
	# "İşçi yer değiştirince üretim süresi değişiyor" şartı.
	var fast := _minutes_to_cut(&"emre")
	var slow := _minutes_to_cut(&"hasan_usta")
	assert_lt(fast, slow)
	assert_eq(fast, ceili(40 / 1.4))
	assert_eq(slow, ceili(40 / 0.85))


func _minutes_to_cut(worker_id: StringName) -> int:
	var session := GameSession.new(1, _data)
	session.workers.assign(worker_id, &"cutting")
	session.time.start_workday()
	session.production.release(&"chair")
	var minutes := 0
	while session.production.stations[&"cutting"].current != null and minutes < 200:
		session.tick_minute()
		minutes += 1
	return minutes
