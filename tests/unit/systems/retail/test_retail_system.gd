extends GutTest
## Perakende mağazası: taşıyıcı fazla stoku rafa götürür, müşteri raftan alır ya da eli boş gider,
## satış parası kasaya girer, siparişlerin ihtiyacına dokunulmaz.
const EARLY_CALENDAR := preload("res://tests/fixtures/early_calendar.gd")

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = EARLY_CALENDAR.load_data()
	_session = GameSession.new(3, _data)
	_session.story.pending.clear()


func _stock(product_id: StringName, count: int) -> void:
	for i in count:
		_session.production.finished.append(ProductionJob.new(1000 + i, _data.products[product_id]))


func _carrier_round_trip() -> void:
	for i in _data.config.retail_trip_minutes + 1:
		_session.retail.tick_minute(_session.production, _session.economy, 1, 1)


func test_config_loaded() -> void:
	assert_gt(_data.config.retail_customers_per_day, 0)
	assert_gt(_data.config.retail_shelf_capacity, 0)
	assert_true(_data.config.retail_demand.has(&"chair"))
	assert_eq(_data.errors, [] as Array[String], "\n".join(_data.errors))


func test_carrier_moves_spare_stock_to_shelf() -> void:
	_data.config.retail_customers_per_day = 0
	_stock(&"chair", 3)
	watch_signals(_session.retail)
	_session.retail.tick_minute(_session.production, _session.economy, 1, 1)
	assert_eq(_session.retail.carrier_load.size(), _data.config.retail_items_per_trip)
	assert_eq(_session.production.finished_count(&"chair"), 3 - _data.config.retail_items_per_trip)
	assert_signal_emitted(_session.retail, "carrier_departed")
	_carrier_round_trip()
	assert_eq(_session.retail.shelf_count(&"chair"), _data.config.retail_items_per_trip)
	assert_signal_emitted(_session.retail, "carrier_delivered")
	assert_signal_emitted(_session.retail, "carrier_returned")


func test_order_needs_are_not_carried() -> void:
	_data.config.retail_customers_per_day = 0
	var order := OrderDef.new()
	order.id = &"test_order"
	order.product_id = &"chair"
	order.quantity = 2
	order.unit_price = 1000
	order.due_day = 5
	_session.economy.accepted.append(OrderState.new(order))
	_stock(&"chair", 2)
	_carrier_round_trip()
	assert_eq(_session.retail.shelf_count(&"chair"), 0, "Siparişin ürünü depoda kalır")
	assert_eq(_session.production.finished_count(&"chair"), 2)


func test_shelf_capacity_limits_carrying() -> void:
	_data.config.retail_customers_per_day = 0
	_data.config.retail_shelf_capacity = 1
	_stock(&"chair", 5)
	_carrier_round_trip()
	_carrier_round_trip()
	assert_eq(_session.retail.shelf_total(), 1)


func test_customer_buys_from_shelf_and_pays() -> void:
	_data.config.retail_customers_per_day = 600
	_data.config.retail_customers_start = 600
	_data.config.retail_demand = {&"chair": 1}
	_session.retail.shelf[&"chair"] = 1
	var before := _session.economy.money
	watch_signals(_session.retail)
	_session.retail.tick_minute(_session.production, _session.economy, 1, 1)
	assert_eq(_session.retail.shelf_count(&"chair"), 0)
	assert_eq(_session.economy.money, before + _data.products[&"chair"].sale_price)
	assert_eq(_session.retail.sold_today[&"chair"], 1)
	assert_signal_emitted(_session.retail, "customer_served")


func test_customer_leaves_empty_handed() -> void:
	_data.config.retail_customers_per_day = 600
	_data.config.retail_customers_start = 600
	_data.config.retail_demand = {&"table": 1}
	watch_signals(_session.retail)
	_session.retail.tick_minute(_session.production, _session.economy, 1, 1)
	assert_eq(_session.retail.missed_today[&"table"], 1)
	assert_signal_emitted(_session.retail, "customer_missed")


func test_only_unlocked_products_are_wanted() -> void:
	var wanted := _session.retail.wanted_products(1)
	assert_true(wanted.has(&"chair"))
	assert_false(wanted.has(&"wardrobe"), "Dolap 1. aşamada yapılamaz")


func test_reputation_changes_customer_count() -> void:
	var retail := _session.retail
	var step := _data.config.retail_reputation_step
	var base := retail.expected_customers(50, 100)
	assert_almost_eq(retail.expected_customers(50 + 2 * step, 100), base + 2.0, 0.001)
	assert_almost_eq(retail.expected_customers(50 - 2 * step, 100), base - 2.0, 0.001)


func test_new_store_starts_with_few_customers() -> void:
	var retail := _session.retail
	var config := _data.config
	assert_almost_eq(retail.expected_customers(50, 1), float(config.retail_customers_start), 0.001)
	var later := 1 + config.retail_growth_every_days
	assert_almost_eq(
		retail.expected_customers(50, later), config.retail_customers_start + 1.0, 0.001
	)
	assert_almost_eq(
		retail.expected_customers(50, 1000), float(config.retail_customers_per_day), 0.001
	)


func test_bigger_factory_brings_more_customers() -> void:
	var retail := _session.retail
	var extra := float(_data.config.retail_customers_per_stage)
	assert_gt(extra, 0.0)
	for day: int in [1, 1000]:
		var base := retail.expected_customers(50, day, 1)
		assert_almost_eq(retail.expected_customers(50, day, 2), base + extra, 0.001)
		assert_almost_eq(retail.expected_customers(50, day, 4), base + 3.0 * extra, 0.001)


func test_day_report_and_payroll() -> void:
	assert_eq(
		_session.payroll(), _session.workers.payroll(_data.perks) + _data.config.retail_carrier_wage
	)
	_data.config.retail_customers_per_day = 600
	_data.config.retail_customers_start = 600
	_data.config.retail_demand = {&"chair": 1}
	_session.retail.shelf[&"chair"] = 2
	_session.time.start_workday()
	while _session.time.phase == TimeSystem.Phase.WORKDAY:
		_session.tick_minute()
	var report := _session.last_report
	assert_eq(report.retail_sold.get(&"chair", 0), 2)
	assert_eq(report.retail_income, 2 * _data.products[&"chair"].sale_price)
	assert_gt(report.retail_missed.get(&"chair", 0), 0)
	assert_eq(report.money_end - report.money_start, report.net())


func test_retail_state_is_saved() -> void:
	_session.retail.shelf[&"chair"] = 4
	_session.retail.carrier_phase = RetailSystem.CarrierPhase.TO_STORE
	_session.retail.carrier_minutes_left = 3
	_session.retail.carrier_load.assign([&"table"])
	var restored := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(_session))), _data
	)
	assert_eq(restored.retail.shelf_count(&"chair"), 4)
	assert_eq(restored.retail.carrier_phase, RetailSystem.CarrierPhase.TO_STORE)
	assert_eq(restored.retail.carrier_load, [&"table"] as Array[StringName])


func test_salesperson_unlocks_and_boosts_customers() -> void:
	var config := _data.config
	assert_false(_session.can_hire_salesperson(), "Başta işe alınamaz")
	_session.time.day = config.retail_salesperson_unlock_day
	assert_true(_session.can_hire_salesperson())
	var before := _session.retail.expected_customers(50, 100)
	var payroll := _session.payroll()
	assert_true(_session.hire_salesperson())
	assert_true(_session.retail.has_salesperson)
	assert_almost_eq(
		_session.retail.expected_customers(50, 100),
		before * (1.0 + config.retail_salesperson_bonus),
		0.001
	)
	assert_eq(_session.payroll(), payroll + config.retail_salesperson_wage)
	assert_false(_session.hire_salesperson(), "İkinci kez alınmaz")


func test_salesperson_is_saved() -> void:
	_session.time.day = _data.config.retail_salesperson_unlock_day
	_session.hire_salesperson()
	var restored := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(_session))), _data
	)
	assert_true(restored.retail.has_salesperson)
