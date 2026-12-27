extends GutTest
## Sipariş üretimi, itibar ve ihracat (görev 4.4, 4.5).
const EARLY_CALENDAR := preload("res://tests/fixtures/early_calendar.gd")

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = EARLY_CALENDAR.load_data()
	_data.config.defect_base_chance = 0.0
	_session = GameSession.new(17, _data)
	_session.choose(0)
	_session.economy.money = 5000000


## Kartlarda oyunu bitirmeyen ilk seçilebilir seçeneği seçer.
func _resolve() -> void:
	while _session.story.has_pending() and not _session.is_over:
		var event := _session.story.current()
		var pick := 0
		for index in event.choices.size():
			var choice := event.choices[index]
			var ends := choice.effects.any(
				func(e: StoryEffectDef) -> bool: return e.type == "end_game"
			)
			if not ends and _session.is_choice_available(choice):
				pick = index
				break
		_session.choose(pick)


func _end_day() -> void:
	if _session.time.phase == TimeSystem.Phase.MORNING:
		_session.start_day()
	while _session.time.phase == TimeSystem.Phase.WORKDAY:
		_session.tick_minute()
	_resolve()


func _next_morning() -> void:
	_end_day()
	_session.advance_day()
	_resolve()


func test_market_data_valid() -> void:
	assert_eq(_data.errors, [] as Array[String], "\n".join(_data.errors))
	assert_eq(_data.markets.size(), 5)


func test_generated_offers_after_first_week() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var empty: Array[StringName] = []
	var offers := OrderGenerator.generate(_data, 8, 1, 50, 0, false, empty, {}, rng)
	assert_eq(offers.size(), _data.config.orders_base)
	for offer in offers:
		assert_true(offer.generated)
		assert_true(OrderGenerator.product_available(_data, offer.product_id, 1))
		assert_gt(offer.due_day, 8)
		assert_false(offer.is_export())


func test_more_offers_with_stage_reputation_and_sales() -> void:
	var low := OrderGenerator.offer_count(_data, 1, 50, 0)
	assert_gt(OrderGenerator.offer_count(_data, 3, 50, 0), low)
	assert_gt(OrderGenerator.offer_count(_data, 1, 100, 0), low)
	assert_gt(OrderGenerator.offer_count(_data, 1, 50, 2), low)
	assert_eq(OrderGenerator.offer_count(_data, 1, 0, 0), OrderGenerator.MIN_OFFERS)


func test_session_generates_offers_from_start_day() -> void:
	var start := _data.config.orders_from_day
	_session.time.day = start - 1
	_next_morning()
	if _session.is_over:
		pass_test("Taksit ödenemedi; bu test üretimi denetler")
		return
	assert_eq(_session.time.day, start)
	assert_true(_session.economy.offers.any(func(o: OrderDef) -> bool: return o.generated))


func test_reputation_moves_with_orders() -> void:
	var start := _session.economy.reputation
	_session.economy.accept(&"day1_ahmet_bey")
	_session.production.finished.append(ProductionJob.new(1, _data.products[&"table"]))
	_end_day()
	assert_eq(_session.economy.reputation, start + EconomySystem.REPUTATION_COMPLETED)
	_session.economy.accept(&"day1_kose_kafe")


func test_failed_order_hurts_reputation() -> void:
	_session.economy.accept(&"day1_kose_kafe")
	var start := _session.economy.reputation
	_next_morning()
	_end_day()
	assert_eq(_session.economy.reputation, start + EconomySystem.REPUTATION_FAILED)


func test_market_needs_stage_and_fee() -> void:
	assert_false(_session.can_open_market(&"middle_east"), "3. aşama gerekir")
	_session.advance_stage()
	_session.advance_stage()
	var before := _session.economy.money
	assert_true(_session.open_market(&"middle_east"))
	assert_eq(_session.economy.money, before - _data.markets[&"middle_east"].entry_cost)
	assert_true(_session.economy.is_market_open(&"middle_east"))


func test_export_paid_after_shipping_with_rate_and_customs() -> void:
	var market := _data.markets[&"germany"]
	var order := OrderDef.new()
	order.id = &"test_export"
	order.customer = "Deneme GmbH"
	order.product_id = &"chair"
	order.quantity = 2
	order.offer_day = 1
	order.due_day = 5
	order.market_id = &"germany"
	order.foreign_unit_price = 100.0
	order.requirements = StoryRequirements.new()
	order.generated = true
	_session.economy.rng.seed = 999
	_data.markets[&"germany"].payment_risk = 0.0
	var batch: Array[OrderDef] = [order]
	_session.economy.add_offers(batch)
	_session.economy.accept(&"test_export")
	for i in 2:
		_session.production.finished.append(ProductionJob.new(70 + i, _data.products[&"chair"]))
	_end_day()
	assert_eq(_session.economy.receivables.size(), 1, "Ödeme yolda")
	assert_eq(_session.last_report.income, 0, "İhracatın parası hemen gelmez")
	var due := _session.economy.receivables[0].due_day
	assert_eq(due, 1 + market.shipping_days)
	while _session.time.day < due and not _session.is_over:
		_session.advance_day()
		_resolve()
		_end_day()
	var rate := _session.economy.rates[&"germany"]
	var expected := roundi(200.0 * rate * (1.0 - market.customs))
	assert_eq(_session.economy.receivables.size(), 0)
	assert_true(_session.last_report.export_payments.size() == 1)
	# Kur, ödeme yapıldıktan sonra o gece bir kez daha dalgalandı: bir günlük oynaklık kadar pay.
	var tolerance := expected * market.volatility * 1.2 + 1.0
	assert_almost_eq(
		float(_session.last_report.export_payments[0].income), float(expected), tolerance
	)


func test_rates_move_daily() -> void:
	var before := _session.economy.rates[&"russia"]
	_end_day()
	assert_ne(_session.economy.rates[&"russia"], before)


func test_generated_orders_survive_save() -> void:
	_session.time.day = 8
	_session.economy.add_offers(
		OrderGenerator.generate(
			_data, 8, 1, 50, 0, false, [] as Array[StringName], {}, _session.economy.rng
		)
	)
	var offer := _session.economy.offers[_session.economy.offers.size() - 1]
	_session.economy.accept(offer.id)
	var loaded := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(_session))), _data
	)
	var accepted_ids: Array[StringName] = []
	for order in loaded.economy.accepted:
		accepted_ids.append(order.id())
	assert_has(accepted_ids, offer.id)
	assert_eq(loaded.economy.reputation, _session.economy.reputation)
	assert_eq(loaded.economy.rates[&"germany"], _session.economy.rates[&"germany"])


## Pazara giriş ücreti ve bekleme karşılığını bulsun: gümrük düştükten sonra ihracat, aynı
## ürünleri alan yurt içi müşterilerin ortalamasından iyi öder.
func test_export_pays_more_than_domestic_after_customs() -> void:
	var customers := _data.customer_list()
	for buyer in customers:
		if not buyer.is_export():
			continue
		var customs := _data.markets[buyer.market_id].customs
		var net := (buyer.price_factor.x + buyer.price_factor.y) / 2.0 * (1.0 - customs)
		var total := 0.0
		var count := 0
		for other in customers:
			if other.is_export():
				continue
			for product_id in other.products:
				if product_id in buyer.products:
					total += (other.price_factor.x + other.price_factor.y) / 2.0
					count += 1
		assert_gt(count, 0)
		assert_gt(net, total / count * 1.1, "%s: net %.2f" % [buyer.id, net])
