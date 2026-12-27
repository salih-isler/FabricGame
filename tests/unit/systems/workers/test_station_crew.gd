extends GutTest
## Bir tezgahta birden çok çalışan: yerler, hız, hata ve kayıt.

var _data: GameData
var _workers: WorkerSystem


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_data.config.fatigue_per_minute = 0.0
	_data.config.morale_speed_effect = 0.0
	_data.config.morale_defect_effect = 0.0
	var stations: Array[StringName] = [&"cutting", &"sanding"]
	_workers = WorkerSystem.new(_data, stations)
	_workers.add_station(&"cnc_1", &"cnc")


func _rate_alone(worker_id: StringName) -> float:
	_workers.assign(worker_id, &"cnc_1")
	var rate := _workers.station_rate(&"cnc_1")
	_workers.unassign(worker_id)
	return rate


func test_capacity_comes_from_station_type() -> void:
	assert_eq(_workers.slot_count(&"cutting"), 1)
	assert_eq(_workers.slot_count(&"cnc_1"), 2)


func test_second_worker_takes_free_slot() -> void:
	_workers.assign(&"emre", &"cnc_1")
	_workers.assign(&"fatma", &"cnc_1")
	assert_eq(_workers.worker_in_slot(&"cnc_1", 0).id(), &"emre")
	assert_eq(_workers.worker_in_slot(&"cnc_1", 1).id(), &"fatma")


func test_chosen_slot_replaces_only_its_occupant() -> void:
	_workers.assign(&"emre", &"cnc_1", 0)
	_workers.assign(&"fatma", &"cnc_1", 1)
	_workers.assign(&"murat", &"cnc_1", 1)
	assert_false(_workers.workers[&"fatma"].is_assigned())
	assert_eq(_workers.workers[&"emre"].station_id, &"cnc_1")
	assert_false(_workers.assign(&"fatma", &"cutting", 1), "Olmayan yere atanamaz")


func test_second_worker_adds_share_of_speed() -> void:
	var a := _rate_alone(&"emre")
	var b := _rate_alone(&"hasan_usta")
	_workers.assign(&"emre", &"cnc_1")
	_workers.assign(&"hasan_usta", &"cnc_1")
	var expected := maxf(a, b) + minf(a, b) * _data.config.extra_worker_share
	assert_almost_eq(_workers.station_rate(&"cnc_1"), expected, 0.0001)


func test_other_continues_when_one_is_away() -> void:
	var alone := _rate_alone(&"emre")
	_workers.assign(&"emre", &"cnc_1")
	_workers.assign(&"fatma", &"cnc_1")
	_workers.workers[&"fatma"].hauling = true
	assert_almost_eq(_workers.station_rate(&"cnc_1"), alone, 0.0001)
	_workers.workers[&"emre"].break_left = 5
	assert_eq(_workers.station_rate(&"cnc_1"), 0.0)


func test_defect_chance_is_average() -> void:
	_workers.assign(&"emre", &"cutting")
	var a := _workers.defect_chance(&"cutting")
	_workers.assign(&"hasan_usta", &"cutting")
	var b := _workers.defect_chance(&"cutting")
	_workers.assign(&"emre", &"cnc_1")
	_workers.assign(&"hasan_usta", &"cnc_1")
	assert_almost_eq(_workers.defect_chance(&"cnc_1"), (a + b) / 2.0, 0.0001)


func test_defect_maker_is_in_crew() -> void:
	_workers.assign(&"emre", &"cnc_1")
	_workers.assign(&"fatma", &"cnc_1")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 30:
		assert_has([&"emre", &"fatma"], _workers.defect_maker(&"cnc_1", rng))


func test_station_speed_scales_rate() -> void:
	var before := _rate_alone(&"emre")
	_data.stations[&"cnc"].speed = 1.5
	assert_almost_eq(_rate_alone(&"emre"), before * 1.5, 0.0001)


func test_restore_gives_distinct_slots() -> void:
	_workers.workers[&"emre"].station_id = &"cnc_1"
	_workers.workers[&"fatma"].station_id = &"cnc_1"
	_workers.restore_slots()
	assert_not_null(_workers.worker_in_slot(&"cnc_1", 0))
	assert_not_null(_workers.worker_in_slot(&"cnc_1", 1))
