extends GutTest
## İşe alım, yöneticiler ve yan haklar (Aşama 4: 4.1–4.3).

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_data.config.defect_base_chance = 0.0
	_session = GameSession.new(13, _data)
	_session.choose(0)
	_session.economy.money = 1000000


func _go_to_day(day: int, stage: int = 1) -> void:
	_session.time.day = day
	while _session.facility.stage < stage:
		_session.advance_stage()


func _perks_of(candidate_id: StringName) -> Array[StringName]:
	return _data.candidates[candidate_id].perks.duplicate()


func test_people_data_valid() -> void:
	assert_eq(_data.errors, [] as Array[String], "\n".join(_data.errors))
	assert_eq(_data.manager_classes.size(), 5)
	assert_gt(_data.candidates.size(), 8)


func test_candidates_open_by_day_and_stage() -> void:
	assert_eq(_session.hiring.open_candidates(1, 1).size(), 0)
	var day_two := _session.hiring.open_candidates(2, 1)
	assert_true(day_two.any(func(c: CandidateDef) -> bool: return c.id == &"ayse"))
	var managers_stage_one := _session.hiring.open_candidates(12, 1).filter(
		func(c: CandidateDef) -> bool: return c.is_manager()
	)
	assert_eq(managers_stage_one.size(), 0, "Yöneticiler 2. aşamadan sonra başvurur")


func test_reference_reveals_truth_and_costs() -> void:
	var before := _session.economy.money
	assert_true(_session.call_reference(&"baris"))
	assert_eq(_session.economy.money, before - HiringSystem.REFERENCE_COST)
	assert_has(_session.hiring.referenced, &"baris")
	assert_false(_session.call_reference(&"baris"), "İki kez aranmaz")


func test_interview_range_contains_truth() -> void:
	var found := _session.hiring.interview(&"kemal")
	var truth := _data.candidates[&"kemal"].worker.stat(&"speed")
	assert_true(truth >= found.x and truth <= found.y)


func test_full_offer_hires_worker() -> void:
	_go_to_day(3)
	var candidate := _data.candidates[&"kemal"]
	var result := _session.make_offer(&"kemal", candidate.expected_wage, _perks_of(&"kemal"))
	assert_eq(result, HiringSystem.Result.ACCEPTED)
	assert_has(_session.workers.workers, &"kemal")
	assert_false(_session.workers.workers[&"kemal"].original)
	assert_true(_session.knowledge.estimates.has(&"kemal"), "Yeni işçinin tahminleri açılır")


func test_low_offer_counters_then_rejects() -> void:
	var candidate := _data.candidates[&"ayse"]
	var low := roundi(candidate.expected_wage * 0.9)
	assert_eq(_session.make_offer(&"ayse", low, []), HiringSystem.Result.COUNTER)
	assert_eq(_session.make_offer(&"ayse", low, []), HiringSystem.Result.REJECTED)
	assert_has(_session.hiring.closed, &"ayse")


func test_generous_offer_covers_missing_perk() -> void:
	var candidate := _data.candidates[&"kemal"]
	var generous := roundi(candidate.expected_wage * 1.15)
	assert_eq(_session.make_offer(&"kemal", generous, []), HiringSystem.Result.ACCEPTED)


func test_candidate_lost_to_rival() -> void:
	var candidate := _data.candidates[&"ayse"]
	watch_signals(_session)
	_session.time.day = candidate.deadline_day()
	_session.start_day()
	while _session.time.phase == TimeSystem.Phase.WORKDAY:
		_session.tick_minute()
	assert_has(_session.hiring.closed, &"ayse")
	assert_signal_emitted(_session, "candidates_lost")


func test_hired_worker_can_work() -> void:
	_go_to_day(3)
	var candidate := _data.candidates[&"kemal"]
	_session.make_offer(&"kemal", candidate.expected_wage, _perks_of(&"kemal"))
	assert_true(_session.workers.assign(&"kemal", &"cutting"))
	assert_gt(_session.workers.station_rate(&"cutting"), 0.0)


func test_payroll_includes_hires_and_perks() -> void:
	var before := _session.payroll()
	_go_to_day(3)
	var candidate := _data.candidates[&"kemal"]
	_session.make_offer(&"kemal", candidate.expected_wage, _perks_of(&"kemal"))
	var lunch := _data.perks[&"lunch"].daily_cost
	assert_eq(_session.payroll(), before + candidate.expected_wage + lunch)


func test_fire_worker_lowers_morale_of_others() -> void:
	var fatma_before := _session.workers.workers[&"fatma"].morale
	_session.fire_worker(&"murat")
	assert_does_not_have(_session.workers.workers, &"murat")
	assert_eq(_session.workers.original_count(), 3)
	assert_lt(_session.workers.workers[&"fatma"].morale, fatma_before)


func test_broken_promise_hurts_worker_morale() -> void:
	_go_to_day(3)
	var candidate := _data.candidates[&"kemal"]
	_session.make_offer(&"kemal", candidate.expected_wage, _perks_of(&"kemal"))
	var kemal := _session.workers.workers[&"kemal"]
	var before := kemal.morale
	_session.revoke_perk(&"kemal", &"lunch")
	assert_lt(kemal.morale, before - 10)
	assert_does_not_have(kemal.perks, &"lunch")


func test_manager_effect_applies_and_leaves() -> void:
	_go_to_day(12, 2)
	var candidate := _data.candidates[&"usta_rifat"]
	_session.workers.assign(&"emre", &"cutting")
	var base := _session.workers.station_rate(&"cutting")
	var result := _session.make_offer(
		&"usta_rifat", candidate.expected_wage, _perks_of(&"usta_rifat")
	)
	assert_eq(result, HiringSystem.Result.ACCEPTED)
	assert_eq(_session.managers.managers.size(), 1)
	assert_gt(_session.workers.station_rate(&"cutting"), base, "Üretim müdürü hızlandırır")
	_session.revoke_perk(&"usta_rifat", &"lunch")
	assert_eq(_session.managers.managers.size(), 0, "Sözü tutulmayan yönetici ayrılır")
	assert_almost_eq(_session.workers.station_rate(&"cutting"), base, 0.0001)


func test_foreman_reduces_defects() -> void:
	_go_to_day(8, 2)
	_data.config.defect_base_chance = 0.3
	_session.workers.assign(&"emre", &"cutting")
	var before := _session.workers.defect_chance(&"cutting")
	_session.make_offer(
		&"foreman_nuri", _data.candidates[&"foreman_nuri"].expected_wage, _perks_of(&"foreman_nuri")
	)
	assert_lt(_session.workers.defect_chance(&"cutting"), before)


func test_shift_supervisor_extends_workday() -> void:
	_go_to_day(18, 3)
	_session.make_offer(
		&"shift_kadir", _data.candidates[&"shift_kadir"].expected_wage, _perks_of(&"shift_kadir")
	)
	_session.start_day()
	while _session.time.phase == TimeSystem.Phase.WORKDAY:
		_session.tick_minute()
	while _session.story.has_pending():
		_session.choose(0)
	_session.advance_day()
	assert_eq(_session.time.work_end, _data.config.work_end + 120)


func test_scheming_manager_traits_reveal_and_steal() -> void:
	_go_to_day(15, 3)
	_session.make_offer(
		&"transfer_cem", _data.candidates[&"transfer_cem"].expected_wage, _perks_of(&"transfer_cem")
	)
	var manager := _session.managers.get_manager(&"transfer_cem")
	assert_false(manager.traits_revealed())
	for i in ManagerState.TRAIT_REVEAL_DAYS:
		_session.start_day()
		while _session.time.phase == TimeSystem.Phase.WORKDAY:
			_session.tick_minute()
		while _session.story.has_pending():
			_session.choose(0)
		if _session.is_over:
			break
		_session.advance_day()
		while _session.story.has_pending():
			_session.choose(0)
	assert_true(manager.traits_revealed())
	assert_lt(_session.last_report.other, 0, "İş çeviren yönetici kasadan götürür")


func test_people_survive_save() -> void:
	_go_to_day(12, 2)
	_session.make_offer(&"kemal", 1300, _perks_of(&"kemal"))
	_session.make_offer(&"usta_rifat", 2400, _perks_of(&"usta_rifat"))
	_session.fire_worker(&"murat")
	_session.call_reference(&"baris")
	var loaded := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(_session))), _data
	)
	assert_has(loaded.workers.workers, &"kemal")
	assert_does_not_have(loaded.workers.workers, &"murat")
	assert_eq(loaded.workers.workers[&"kemal"].wage, 1300)
	assert_eq(loaded.managers.managers.size(), 1)
	assert_has(loaded.hiring.referenced, &"baris")
	assert_eq(loaded.payroll(), _session.payroll())
