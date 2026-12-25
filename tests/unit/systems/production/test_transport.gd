extends GutTest
## Ürünleri tezgahlar arasında çalışanların taşıması.

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_data.config.defect_base_chance = 0.0
	_data.config.fatigue_per_minute = 0.0
	_data.config.retail_shelf_capacity = 0
	_session = GameSession.new(3, _data)


func _staff_all() -> void:
	_session.workers.assign(&"murat", &"cutting")
	_session.workers.assign(&"fatma", &"sanding")
	_session.workers.assign(&"emre", &"assembly")
	_session.workers.assign(&"hasan_usta", &"painting")


func _tick(minutes: int) -> void:
	for i in minutes:
		_session.production.tick_minute()


## Kesimi biten ürün çıkışa düşene kadar ilerletir.
func _tick_until_picked_up() -> void:
	var guard := 0
	while _session.production.in_transit.is_empty() and guard < 500:
		_tick(1)
		guard += 1


func test_product_waits_when_nobody_can_carry() -> void:
	_session.workers.assign(&"murat", &"cutting")
	for worker in _session.workers.worker_list():
		if worker.id() != &"murat":
			worker.break_left = 100000
	_session.production.release(&"chair")
	var cutting := _session.production.stations[&"cutting"]
	_session.production.stations[&"cutting"].progress = 1000.0
	_session.workers.workers[&"murat"].break_left = 0
	_tick(1)
	assert_eq(_session.production.in_transit.size(), 1, "Kendi işçisi taşır")
	assert_eq(_session.production.stations[&"sanding"].queue.size(), 0, "Kendiliğinden geçmez")
	assert_eq(cutting.outbox.size(), 0)


func test_idle_worker_carries_before_machine_worker() -> void:
	_session.workers.assign(&"murat", &"cutting")
	_session.production.release(&"chair")
	_tick_until_picked_up()
	assert_false(_session.workers.workers[&"murat"].hauling, "Boşta işçi varken tezgah durmaz")
	assert_eq(_session.production.transport.tasks.size(), 1)


func test_machine_stops_while_its_worker_carries() -> void:
	_staff_all()
	_session.production.release(&"chair")
	_session.production.release(&"chair")
	_tick_until_picked_up()
	assert_true(_session.workers.workers[&"murat"].hauling)
	assert_eq(_session.workers.station_rate(&"cutting"), 0.0)
	_tick(10)
	assert_false(_session.workers.workers[&"murat"].hauling, "Taşıyıp döner")
	assert_gt(_session.workers.station_rate(&"cutting"), 0.0)


func test_chair_reaches_storage_by_hand() -> void:
	_staff_all()
	_session.production.release(&"chair")
	_tick(400)
	assert_eq(_session.production.finished.size(), 1)
	assert_eq(_session.production.jobs_in_progress(), 0)


func test_defective_goes_to_rejects_by_hand() -> void:
	_staff_all()
	var job := _session.production.release(&"chair")
	job.defects.append(ProductDefect.new(&"cutting", "Eğri kesim", &"murat"))
	_data.config.defect_fix_chance = 0.0
	_tick(400)
	assert_eq(_session.production.rejected.size(), 1)
	assert_eq(_session.production.finished.size(), 0)


func test_farther_machine_takes_longer() -> void:
	var transport := _session.production.transport
	var near := transport.minutes_between(Vector2i(2, 4), Vector2i(4, 4))
	var far := transport.minutes_between(Vector2i(2, 4), Vector2i(11, 4))
	assert_gt(far, near)


func test_full_storage_stops_last_machine() -> void:
	_staff_all()
	_session.production.storage_capacity = 0
	for i in 5:
		_session.production.release(&"chair")
	_tick(1500)
	var painting := _session.production.stations[&"painting"]
	assert_true(painting.blocked)
	assert_eq(painting.outbox.size(), _data.config.transport_output_limit)
	assert_eq(_session.production.finished.size(), 0)
	_session.production.storage_capacity = 10
	_tick(1500)
	assert_eq(_session.production.finished.size(), 5)


func test_storage_never_exceeds_capacity() -> void:
	_session.production.storage_capacity = 1
	_staff_all()
	for i in 4:
		_session.production.release(&"chair")
	_tick(1500)
	assert_eq(_session.production.finished.size(), 1)


func test_fired_carrier_leaves_product_behind() -> void:
	_staff_all()
	_session.production.release(&"chair")
	_tick_until_picked_up()
	_session.fire_worker(&"murat")
	assert_eq(_session.production.in_transit.size(), 0)
	assert_eq(_session.production.stations[&"cutting"].outbox.size(), 1, "Ürün kaybolmaz")
	_tick(400)
	assert_eq(_session.production.finished.size(), 1, "Başka biri taşır")


func test_every_minute_survives_save() -> void:
	# Taşımanın her ayağında (alma, götürme, dönüş) kaydedilen oyun aynı sürer.
	_staff_all()
	_session.start_day()
	for i in 3:
		_session.production.release(&"chair")
	for i in 60:
		_session.tick_minute()
		if i < 40:
			continue
		var saved := SaveSystem.to_dict(_session)
		var loaded := SaveSystem.from_dict(JSON.parse_string(JSON.stringify(saved)), _data)
		assert_eq(JSON.stringify(SaveSystem.to_dict(loaded)), JSON.stringify(saved), "dk %d" % i)
		for j in 200:
			loaded.tick_minute()
		assert_eq(loaded.production.jobs_in_progress() + loaded.production.finished.size(), 3)
