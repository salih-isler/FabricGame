extends GutTest
## Hız, dikkat ve hatalı ürün kuralları (görev 1.6).

var _data: GameData


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_data.config.morale_defect_effect = 0.0


func _session_with(assignments: Dictionary, seed_value: int = 7) -> GameSession:
	var session := GameSession.new(seed_value, _data)
	for worker_id in assignments:
		session.workers.assign(worker_id, assignments[worker_id])
	session.time.start_workday()
	return session


## Herkesin dikkatini sıfırlar: taban olasılık doğrudan uygulanır, sonuç kesinleşir.
func _zero_attention() -> void:
	for worker in _data.workers.values():
		worker.stats[&"attention"] = 0


func _run_chairs(session: GameSession, count: int) -> void:
	for i in count:
		session.production.release(&"chair")
	var guard := 0
	while session.production.jobs_in_progress() > 0 and guard < 20000:
		session.production.tick_minute()
		guard += 1


func _all_stations(worker_id: StringName) -> Dictionary:
	# Aynı işçiyi her istasyona koyamayız; dört farklı işçiyle doldur, test edileni kesime koy.
	var others: Array[StringName] = [&"fatma", &"murat", &"hasan_usta", &"emre"]
	others.erase(worker_id)
	return {
		worker_id: &"cutting",
		others[0]: &"sanding",
		others[1]: &"assembly",
		others[2]: &"painting",
	}


func test_defect_chance_formula() -> void:
	var session := _session_with({&"emre": &"cutting", &"hasan_usta": &"sanding"})
	var base := _data.config.defect_base_chance
	assert_almost_eq(session.workers.defect_chance(&"cutting"), base * 0.7, 0.0001)
	assert_almost_eq(session.workers.defect_chance(&"sanding"), base * 0.1, 0.0001)
	assert_eq(session.workers.defect_chance(&"painting"), 0.0)


func test_no_defects_when_base_chance_zero() -> void:
	_data.config.defect_base_chance = 0.0
	var session := _session_with(_all_stations(&"emre"))
	_run_chairs(session, 10)
	assert_eq(session.production.rejected.size(), 0)
	assert_eq(session.production.finished.size(), 10)


func test_certain_defect_goes_to_rejects() -> void:
	_data.config.defect_base_chance = 1.0
	_data.config.defect_fix_chance = 0.0
	_zero_attention()
	var session := _session_with(_all_stations(&"emre"))
	_run_chairs(session, 3)
	assert_eq(session.production.finished.size(), 0)
	assert_eq(session.production.rejected.size(), 3)
	var defect := session.production.rejected[0].defects[0]
	assert_eq(defect.station_id, &"cutting")
	assert_eq(defect.worker_id, &"emre")
	assert_has(_data.stations[&"cutting"].defects, defect.description)


func test_careless_worker_makes_more_defects() -> void:
	# "Dikkatsiz işçi daha çok hatalı ürün çıkarıyor" şartı; çok sayıda üründe istatistiksel.
	_data.config.defect_fix_chance = 0.0
	var careless := _defects_at_cutting(&"emre")
	var careful := _defects_at_cutting(&"hasan_usta")
	assert_gt(careless, careful * 2, "Emre: %d, Hasan: %d" % [careless, careful])


func test_same_seed_same_result() -> void:
	var first := _session_with(_all_stations(&"emre"), 42)
	var second := _session_with(_all_stations(&"emre"), 42)
	_run_chairs(first, 20)
	_run_chairs(second, 20)
	assert_eq(first.production.rejected.size(), second.production.rejected.size())


func test_hasan_fixes_incoming_defects() -> void:
	_data.config.defect_fix_chance = 1.0
	var session := _session_with(
		{
			&"emre": &"cutting",
			&"fatma": &"sanding",
			&"hasan_usta": &"assembly",
			&"murat": &"painting"
		}
	)
	watch_signals(session.production)
	# Herkes kesin hata yapar; montajdaki Hasan gelen hatayı kesin düzeltir.
	_data.config.defect_base_chance = 1.0
	_zero_attention()
	session.production.release(&"chair")
	var guard := 0
	while session.production.jobs_in_progress() > 0 and guard < 2000:
		session.production.tick_minute()
		guard += 1
	assert_signal_emitted(session.production, "defect_fixed")


func test_fix_chance_only_for_trait() -> void:
	var session := _session_with({&"hasan_usta": &"assembly", &"emre": &"cutting"})
	assert_eq(session.workers.fix_chance(&"assembly"), _data.config.defect_fix_chance)
	assert_eq(session.workers.fix_chance(&"cutting"), 0.0)


func _defects_at_cutting(worker_id: StringName) -> int:
	var session := _session_with(_all_stations(worker_id), 99)
	var made := [0]
	session.production.defect_made.connect(
		func(_job: ProductionJob, defect: ProductDefect) -> void:
			if defect.station_id == &"cutting":
				made[0] += 1
	)
	_run_chairs(session, 200)
	return made[0]
