extends GutTest
## Tahmini değerler (görev 2.1) ve eklentiler (görev 2.3).

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_data.config.defect_base_chance = 0.0
	_data.config.fatigue_per_minute = 0.0
	_session = GameSession.new(3, _data)


func _work(minutes: int) -> void:
	if _session.time.phase == TimeSystem.Phase.MORNING:
		_session.time.start_workday()
	for i in minutes:
		if _session.time.phase != TimeSystem.Phase.WORKDAY:
			_session.time.next_day()
			_session.time.start_workday()
		for station_id in _session.production.stations:
			if _session.production.load_of(station_id) == 0:
				_session.production.release(&"chair")
		_session.tick_minute()


func test_initial_visibility_follows_config() -> void:
	# Hız ve moral baştan aralık olarak, dikkat, dayanıklılık ve ekip uyumu "?" olarak görünür.
	for worker in _session.workers.worker_list():
		var id := worker.id()
		assert_true(_session.knowledge.estimate(id, &"speed").known)
		assert_true(_session.knowledge.estimate(id, &"morale").known)
		assert_eq(_session.knowledge.text(id, &"attention"), "?")
		assert_eq(_session.knowledge.text(id, &"stamina"), "?")
		assert_eq(_session.knowledge.text(id, &"teamwork"), "?")


func test_initial_range_has_configured_width_and_contains_truth() -> void:
	for worker in _session.workers.worker_list():
		var estimate := _session.knowledge.estimate(worker.id(), &"speed")
		assert_eq(estimate.width(), _data.config.knowledge_initial_width)
		assert_true(estimate.contains(worker.definition.stat(&"speed")))


func test_ranges_stay_inside_bounds() -> void:
	for worker in _session.workers.worker_list():
		for stat in WorkerDef.STAT_KEYS:
			var estimate := _session.knowledge.estimate(worker.id(), stat)
			if estimate.known:
				assert_true(
					estimate.low >= 0 and estimate.high <= 100, "%s %s" % [worker.id(), stat]
				)


func test_watching_narrows_range() -> void:
	_session.workers.assign(&"emre", &"cutting")
	var before := _session.knowledge.estimate(&"emre", &"speed").width()
	_work(_data.config.knowledge_observe_minutes * 3)
	var estimate := _session.knowledge.estimate(&"emre", &"speed")
	assert_lt(estimate.width(), before)
	assert_true(estimate.contains(_data.workers[&"emre"].stat(&"speed")))


func test_unassigned_worker_is_not_observed() -> void:
	var before := _session.knowledge.estimate(&"murat", &"speed").width()
	_work(_data.config.knowledge_observe_minutes * 3)
	assert_eq(_session.knowledge.estimate(&"murat", &"speed").width(), before)


func test_attention_revealed_by_observation() -> void:
	_session.workers.assign(&"emre", &"cutting")
	_work(_data.config.knowledge_reveal_minutes[&"attention"] + 1)
	assert_true(_session.knowledge.estimate(&"emre", &"attention").known)


func test_stamina_only_observed_in_afternoon() -> void:
	_session.workers.assign(&"emre", &"cutting")
	# Saat öğleden sonra sınırına gelmeden bir dakika önce dur.
	var morning := _data.config.knowledge_afternoon_start - _data.config.work_start - 1
	_work(morning)
	assert_eq(_session.knowledge.estimate(&"emre", &"stamina").observed, 0.0)
	_work(10)
	assert_gt(_session.knowledge.estimate(&"emre", &"stamina").observed, 0.0)


func test_teamwork_never_revealed_by_watching() -> void:
	_session.workers.assign(&"emre", &"cutting")
	_work(2000)
	assert_false(_session.knowledge.estimate(&"emre", &"teamwork").known)


func test_never_narrower_than_min_width() -> void:
	_session.workers.assign(&"emre", &"cutting")
	_work(3000)
	var estimate := _session.knowledge.estimate(&"emre", &"speed")
	assert_eq(estimate.width(), _data.config.knowledge_min_width)
	assert_true(estimate.contains(_data.workers[&"emre"].stat(&"speed")))


func test_upgrade_locked_until_unlock_day() -> void:
	_session.economy.money = 100000
	assert_false(_session.can_buy_upgrade(&"notebook"), "1. gün kilitli")
	_session.time.day = _data.upgrades[&"notebook"].unlock_day
	assert_true(_session.can_buy_upgrade(&"notebook"))


func test_upgrade_needs_cash_not_credit() -> void:
	_session.time.day = 10
	_session.economy.money = _data.upgrades[&"time_clock"].price - 1
	assert_false(_session.buy_upgrade(&"time_clock"))


func test_time_clock_reveals_stamina_for_everyone() -> void:
	# "Satın alınca tahmin aralığı daralıyor" şartı.
	_session.time.day = 10
	_session.economy.money = 100000
	assert_true(_session.buy_upgrade(&"time_clock"))
	for worker in _session.workers.worker_list():
		var estimate := _session.knowledge.estimate(worker.id(), &"stamina")
		assert_true(estimate.known)
		assert_eq(estimate.width(), _data.upgrades[&"time_clock"].reveal[&"stamina"])
		assert_true(estimate.contains(worker.definition.stat(&"stamina")))
	assert_false(_session.buy_upgrade(&"time_clock"), "İki kez alınamaz")


func test_notebook_doubles_observation() -> void:
	_session.time.day = 10
	_session.economy.money = 100000
	_session.buy_upgrade(&"notebook")
	_session.workers.assign(&"emre", &"cutting")
	_work(10)
	assert_almost_eq(_session.knowledge.estimate(&"emre", &"speed").observed, 20.0, 0.001)


func test_upgrade_cost_in_day_report() -> void:
	_session.time.day = 10
	_session.economy.money = 100000
	_session.buy_upgrade(&"notebook")
	_session.time.start_workday()
	while _session.time.phase == TimeSystem.Phase.WORKDAY:
		_session.tick_minute()
	assert_eq(_session.last_report.investments, _data.upgrades[&"notebook"].price)
