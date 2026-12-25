extends GutTest
## Gizli özelliklerin mekaniği: gevşeyen (Murat), hızlı öğrenen (Emre), rakiple konuşan (Murat).

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_session = GameSession.new(1, _data)
	_session.story.pending.clear()


func _murat() -> WorkerState:
	return _session.workers.workers[&"murat"]


func _emre() -> WorkerState:
	return _session.workers.workers[&"emre"]


func test_slacker_slows_when_unwatched() -> void:
	var workers := _session.workers
	assert_almost_eq(workers.slack_factor(_murat()), WorkerSystem.SLACK_SPEED, 0.001)
	assert_almost_eq(workers.slack_factor(_emre()), 1.0, 0.001, "Gevşek olmayan etkilenmez")


func test_watching_stops_slacking() -> void:
	_session.set_watched_worker(&"murat")
	assert_almost_eq(_session.workers.slack_factor(_murat()), 1.0, 0.001)
	_session.set_watched_worker(&"")
	assert_almost_eq(_session.workers.slack_factor(_murat()), WorkerSystem.SLACK_SPEED, 0.001)


func test_time_clock_supervises() -> void:
	_session.time.day = 4
	_session.economy.money = 100000
	assert_true(_session.buy_upgrade(GameSession.SUPERVISION_UPGRADE))
	assert_true(_session.workers.supervised)
	assert_almost_eq(_session.workers.slack_factor(_murat()), 1.0, 0.001)


func test_slacking_lowers_station_rate() -> void:
	var workers := _session.workers
	workers.assign(&"murat", &"cutting")
	var slow := workers.station_rate(&"cutting")
	_session.set_watched_worker(&"murat")
	assert_almost_eq(slow / workers.station_rate(&"cutting"), WorkerSystem.SLACK_SPEED, 0.001)


func test_fast_learner_learns_from_work_days() -> void:
	var workers := _session.workers
	workers.assign(&"emre", &"assembly")
	var before := workers.defect_chance(&"assembly")
	_emre().worked_today = WorkerSystem.LEARNING_MIN_MINUTES
	workers.end_day()
	assert_eq(_emre().experience_days, 1)
	assert_lt(workers.defect_chance(&"assembly"), before)
	workers.start_day()
	assert_eq(_emre().worked_today, 0)
	workers.end_day()
	assert_eq(_emre().experience_days, 1, "Çalışmadığı gün deneyim sayılmaz")


func test_training_perk_doubles_learning_and_has_cap() -> void:
	_emre().perks.append(WorkerSystem.TRAINING_PERK)
	_emre().worked_today = WorkerSystem.LEARNING_MIN_MINUTES
	_session.workers.end_day()
	assert_eq(_emre().experience_days, 2)
	_emre().experience_days = 100
	var expected := 1.0 - WorkerSystem.LEARNING_MAX
	assert_almost_eq(_session.workers.learning_factor(_emre()), expected, 0.001)


func test_experience_is_saved() -> void:
	_emre().experience_days = 5
	_emre().worked_today = 30
	var restored := SaveSystem.from_dict(SaveSystem.to_dict(_session), _data)
	assert_eq(restored.workers.workers[&"emre"].experience_days, 5)
	assert_eq(restored.workers.workers[&"emre"].worked_today, 30)


func test_rival_steals_an_offer_after_ignored_warning() -> void:
	assert_false(_session.rival_steals_offers())
	_session.story.flags.append(GameSession.RIVAL_FLAG)
	assert_true(_session.rival_steals_offers())
	_session.fire_worker(&"murat")
	assert_false(_session.rival_steals_offers(), "Murat gidince sızıntı biter")
