extends GutTest
const EARLY_CALENDAR := preload("res://tests/fixtures/early_calendar.gd")

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = EARLY_CALENDAR.load_data()
	_data.config.defect_base_chance = 0.0
	_session = GameSession.new(1, _data)


func _finish_day() -> void:
	if _session.time.phase == TimeSystem.Phase.MORNING:
		_session.time.start_workday()
	while _session.time.phase == TimeSystem.Phase.WORKDAY:
		_session.tick_minute()


func test_starting_money_from_config() -> void:
	assert_eq(_session.economy.money, _data.config.starting_money)


func test_day_one_offers_open() -> void:
	var ids: Array[StringName] = []
	for offer in _session.economy.offers:
		ids.append(offer.id)
	assert_eq(ids, [&"day1_ahmet_bey", &"day1_kose_kafe"] as Array[StringName])


func test_accept_moves_offer_to_accepted() -> void:
	assert_true(_session.economy.accept(&"day1_kose_kafe"))
	assert_eq(_session.economy.offers.size(), 1)
	assert_eq(_session.economy.accepted.size(), 1)
	assert_eq(_session.economy.demand_for(&"chair"), 4)
	assert_false(_session.economy.accept(&"day1_kose_kafe"), "İki kez kabul edilemez")


func test_release_pays_materials() -> void:
	var before := _session.economy.money
	assert_not_null(_session.release_product(&"chair"))
	assert_eq(_session.economy.money, before - _data.products[&"chair"].material_cost)


func test_credit_limit_blocks_release() -> void:
	_session.economy.money = -_data.config.credit_limit + 100
	assert_false(_session.can_release(&"chair"))
	assert_null(_session.release_product(&"chair"))
	assert_eq(_session.production.jobs_in_progress(), 0)


func test_unaccepted_offers_expire() -> void:
	_finish_day()
	assert_eq(_session.economy.offers.size(), 0)
	_session.time.next_day()
	var ids: Array[StringName] = []
	for offer in _session.economy.offers:
		ids.append(offer.id)
	assert_eq(ids, [&"day2_okul_kantini"] as Array[StringName])


func test_day_close_delivers_and_pays_wages() -> void:
	_session.economy.accept(&"day1_kose_kafe")
	for i in 2:
		_session.production.finished.append(ProductionJob.new(100 + i, _data.products[&"chair"]))
	var before := _session.economy.money
	watch_signals(_session)
	_finish_day()
	var report := _session.last_report
	assert_signal_emitted(_session, "day_closed")
	assert_eq(report.income, 2 * _data.orders[&"day1_kose_kafe"].unit_price)
	assert_eq(report.wages, 1300 + 900 + 1100 + 1100 + _data.config.retail_carrier_wage)
	assert_eq(_session.economy.money, before + report.income - report.wages)
	assert_eq(_session.economy.accepted[0].delivered, 2)
	assert_eq(_session.production.finished_count(&"chair"), 0, "Teslim edilenler stoktan çıkar")


func test_order_fails_after_due_day() -> void:
	_session.economy.accept(&"day1_kose_kafe")
	_finish_day()
	_session.time.next_day()
	_finish_day()
	assert_eq(_session.last_report.failed_orders.size(), 1)
	assert_eq(_session.economy.failed.size(), 1)
	assert_eq(_session.economy.accepted.size(), 0)


func test_completed_order_leaves_list() -> void:
	_session.economy.accept(&"day1_ahmet_bey")
	_session.production.finished.append(ProductionJob.new(1, _data.products[&"table"]))
	_finish_day()
	assert_eq(_session.last_report.completed_orders.size(), 1)
	assert_eq(_session.economy.completed.size(), 1)


func test_installment_paid_when_money_enough() -> void:
	_data.config.debt_installments = {1: 1000}
	_session.economy.money = 50000
	_finish_day()
	assert_true(_session.last_report.installment_paid)
	assert_false(_session.is_over)


func test_bankrupt_when_installment_unpaid() -> void:
	_data.config.debt_installments = {1: 1000000}
	watch_signals(_session)
	_finish_day()
	assert_false(_session.last_report.installment_paid)
	assert_true(_session.is_over)
	assert_signal_emitted_with_parameters(
		_session, "game_over", [GameSession.ENDING_BANKRUPT, _session.last_report]
	)


func test_no_ticks_after_game_over() -> void:
	_data.config.debt_installments = {1: 1000000}
	_finish_day()
	_session.time.next_day()
	_session.time.start_workday()
	var minute := _session.time.minute_of_day
	_session.tick_minute()
	assert_eq(_session.time.minute_of_day, minute)


func test_reject_only_removes_the_offer() -> void:
	var economy := _session.economy
	var money := economy.money
	var reputation := economy.reputation
	assert_true(economy.reject(&"day1_ahmet_bey"))
	assert_eq(economy.offers.size(), 1)
	assert_eq(economy.offers[0].id, &"day1_kose_kafe")
	assert_true(economy.accepted.is_empty())
	assert_eq(economy.money, money)
	assert_eq(economy.reputation, reputation)
	assert_false(economy.reject(&"day1_ahmet_bey"), "Aynı teklif ikinci kez reddedilemez")
