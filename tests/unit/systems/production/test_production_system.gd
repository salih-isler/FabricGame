extends GutTest

const CHAIR_STATIONS: Array[StringName] = [&"cutting", &"sanding", &"assembly", &"painting"]

var _data: GameData
var _production: ProductionSystem


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_production = ProductionSystem.new(_data)


func _tick(minutes: int) -> void:
	for i in minutes:
		_production.tick_minute()


func _chair() -> ProductDef:
	return _data.products[&"chair"]


func test_creates_state_for_placed_stations() -> void:
	assert_eq(_production.stations.size(), 4)
	for station_id in CHAIR_STATIONS:
		assert_has(_production.stations, station_id)


func test_release_starts_first_station() -> void:
	watch_signals(_production)
	var job := _production.release(&"chair")
	assert_not_null(job)
	assert_eq(_production.stations[&"cutting"].current, job)
	assert_signal_emitted(_production, "job_started")


func test_release_unknown_product_fails() -> void:
	assert_null(_production.release(&"spaceship"))
	assert_push_error("Üretilemeyen ürün")


func test_chair_passes_all_four_stations_in_order() -> void:
	var visited: Array[StringName] = []
	_production.job_started.connect(
		func(_job: ProductionJob, station_id: StringName) -> void: visited.append(station_id)
	)
	_production.release(&"chair")
	_tick(_chair().total_minutes())
	assert_eq(visited, CHAIR_STATIONS)
	assert_eq(_production.finished.size(), 1)
	assert_eq(_production.jobs_in_progress(), 0)


func test_chair_takes_exactly_recipe_minutes() -> void:
	_production.release(&"chair")
	_tick(_chair().total_minutes() - 1)
	assert_eq(_production.finished.size(), 0, "Bir dakika eksikken bitmemeli")
	_tick(1)
	assert_eq(_production.finished.size(), 1)


func test_second_job_waits_in_queue() -> void:
	var first := _production.release(&"chair")
	var second := _production.release(&"chair")
	var cutting := _production.stations[&"cutting"]
	assert_eq(cutting.current, first)
	assert_eq(cutting.queue, [second] as Array[ProductionJob])
	assert_eq(_production.load_of(&"cutting"), 2)


func test_queue_follows_bottleneck() -> void:
	# Kesim (40 dk) montajdan (45 dk) hızlı; iki sandalyede ikincisi montajda beklemeli.
	_production.release(&"chair")
	_production.release(&"chair")
	var steps := _chair().steps
	var second_reaches_assembly := steps[0].minutes * 2 + steps[1].minutes
	_tick(second_reaches_assembly)
	var assembly := _production.stations[&"assembly"]
	assert_true(assembly.is_busy())
	assert_eq(assembly.queue.size(), 1, "İkinci sandalye montaj kuyruğunda")


func test_two_chairs_pipeline_total_time() -> void:
	_production.release(&"chair")
	_production.release(&"chair")
	# İkinci sandalye, ilkinin en uzun adımı (montaj 45) kadar arkadan gelir.
	var expected := _chair().total_minutes() + 45
	_tick(expected - 1)
	assert_eq(_production.finished.size(), 1)
	_tick(1)
	assert_eq(_production.finished.size(), 2)


func test_progress_ratio() -> void:
	_production.release(&"chair")
	_tick(20)
	assert_almost_eq(_production.stations[&"cutting"].progress_ratio(), 0.5, 0.001)


func test_busy_minutes_counted() -> void:
	_production.release(&"chair")
	_tick(10)
	assert_eq(_production.stations[&"cutting"].busy_minutes, 10)
	assert_eq(_production.stations[&"sanding"].busy_minutes, 0)


func test_signals_for_move_and_finish() -> void:
	watch_signals(_production)
	_production.release(&"chair")
	_tick(_chair().total_minutes())
	assert_signal_emit_count(_production, "job_moved", 3)
	assert_signal_emit_count(_production, "job_finished", 1)


func test_session_only_produces_during_workday() -> void:
	var session := GameSession.new(1, _data)
	session.workers.assign(&"fatma", &"cutting")
	session.production.release(&"chair")
	session.tick_minute()
	assert_eq(session.production.stations[&"cutting"].progress, 0.0, "Sabah üretim yok")
	session.time.start_workday()
	session.tick_minute()
	var expected := session.workers.speed_multiplier(session.workers.workers[&"fatma"])
	assert_almost_eq(session.production.stations[&"cutting"].progress, expected, 0.0001)
