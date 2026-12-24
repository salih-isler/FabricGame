extends GutTest
## Dayanıklılık, yorgunluk, mola ve moral (görev 2.2) ile süreli etkiler (görev 2.6).

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_data.config.defect_base_chance = 0.0
	_session = GameSession.new(1, _data)


func _work_minutes(minutes: int) -> void:
	if _session.time.phase == TimeSystem.Phase.MORNING:
		_session.time.start_workday()
	for i in minutes:
		# İstasyonlar boş kalmasın.
		for station_id in _session.production.stations:
			if _session.production.load_of(station_id) == 0:
				_session.production.release(&"chair")
		_session.tick_minute()


func test_working_worker_gets_tired() -> void:
	_session.workers.assign(&"emre", &"cutting")
	_work_minutes(60)
	assert_gt(_session.workers.workers[&"emre"].fatigue, 0.0)


func test_idle_worker_does_not_get_tired() -> void:
	_work_minutes(60)
	assert_eq(_session.workers.workers[&"murat"].fatigue, 0.0)


func test_low_stamina_tires_faster() -> void:
	# Hasan dayanıklılık 40, Emre 80.
	var hasan := _session.workers.workers[&"hasan_usta"]
	var emre := _session.workers.workers[&"emre"]
	assert_gt(_session.workers.fatigue_gain(hasan), _session.workers.fatigue_gain(emre))


func test_tired_worker_is_slower() -> void:
	_session.workers.assign(&"emre", &"cutting")
	var fresh := _session.workers.station_rate(&"cutting")
	_session.workers.workers[&"emre"].fatigue = 0.8
	assert_lt(_session.workers.station_rate(&"cutting"), fresh)


func test_break_when_threshold_reached() -> void:
	_session.workers.assign(&"emre", &"cutting")
	var emre := _session.workers.workers[&"emre"]
	emre.fatigue = _data.config.break_threshold - 0.0001
	watch_signals(_session.workers)
	_work_minutes(2)
	assert_signal_emitted_with_parameters(_session.workers, "break_started", [&"emre"])
	assert_true(emre.is_on_break())
	assert_eq(_session.workers.station_rate(&"cutting"), 0.0, "Moladaki işçi üretmez")


func test_break_ends_and_recovers() -> void:
	_session.workers.assign(&"emre", &"cutting")
	var emre := _session.workers.workers[&"emre"]
	emre.fatigue = 0.9
	emre.break_left = 1
	watch_signals(_session.workers)
	_work_minutes(1)
	assert_signal_emitted(_session.workers, "break_ended")
	assert_almost_eq(emre.fatigue, 0.9 - _data.config.break_recovery, 0.0001)


func test_new_day_resets_fatigue() -> void:
	_session.workers.assign(&"emre", &"cutting")
	_work_minutes(_session.time.work_end - _session.time.work_start)
	_session.time.next_day()
	assert_eq(_session.workers.workers[&"emre"].fatigue, 0.0)


func test_morale_affects_speed_and_defects() -> void:
	_session.workers.assign(&"fatma", &"cutting")
	var fatma := _session.workers.workers[&"fatma"]
	_data.config.defect_base_chance = 0.3
	fatma.morale = 90.0
	var happy_rate := _session.workers.station_rate(&"cutting")
	var happy_defect := _session.workers.defect_chance(&"cutting")
	fatma.morale = 20.0
	assert_lt(_session.workers.station_rate(&"cutting"), happy_rate)
	assert_gt(_session.workers.defect_chance(&"cutting"), happy_defect)


func test_overwork_lowers_morale_at_day_end() -> void:
	var murat := _session.workers.workers[&"murat"]
	var before := murat.morale
	murat.fatigue = 0.95
	_session.workers.end_day()
	assert_almost_eq(murat.morale, before - _data.config.morale_overwork_penalty, 0.0001)


func test_morale_drifts_back_overnight() -> void:
	var murat := _session.workers.workers[&"murat"]
	murat.morale = 10.0
	_session.workers.start_day()
	assert_gt(murat.morale, 10.0)
	assert_lt(murat.morale, float(murat.definition.stat(&"morale")))


func _effect(id: StringName, days: int) -> ActiveEffect:
	var effect := ActiveEffect.new()
	effect.id = id
	effect.title = "Deneme"
	effect.days_left = days
	return effect


func test_effect_changes_speed_until_it_expires() -> void:
	# "Seçim ertesi günü değiştiriyor, süresi dolunca bitiyor" şartının sistem tarafı.
	_session.workers.assign(&"emre", &"cutting")
	var base := _session.workers.station_rate(&"cutting")
	var boost := _effect(&"yemek", 1)
	boost.speed_multiplier = 1.2
	_session.effects.add(boost)
	assert_almost_eq(_session.workers.station_rate(&"cutting"), base * 1.2, 0.0001)
	_session.effects.end_day()
	assert_false(_session.effects.has_effect(&"yemek"))
	assert_almost_eq(_session.workers.station_rate(&"cutting"), base, 0.0001)


func test_effect_targets_single_worker() -> void:
	var effect := _effect(&"emre_ozel", 2)
	effect.target = &"emre"
	effect.defect_multiplier = 0.0
	_session.effects.add(effect)
	assert_eq(_session.effects.defect_factor(&"emre"), 0.0)
	assert_eq(_session.effects.defect_factor(&"fatma"), 1.0)


func test_readding_effect_refreshes_duration() -> void:
	_session.effects.add(_effect(&"mesai", 1))
	_session.effects.add(_effect(&"mesai", 3))
	assert_eq(_session.effects.effects.size(), 1)
	assert_eq(_session.effects.effects[0].days_left, 3)


func test_effect_morale_applied_at_day_end() -> void:
	var effect := _effect(&"ezilme", 2)
	effect.morale_per_day = -10.0
	_session.effects.add(effect)
	var murat := _session.workers.workers[&"murat"]
	var before := murat.morale
	_session.workers.end_day()
	assert_almost_eq(murat.morale, before - 10.0, 0.0001)
