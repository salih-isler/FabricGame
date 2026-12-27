extends GutTest
## İlk iki haftayı baştan sona otomatik oynatır. Hem denge hem de hata avı içindir:
## mantıklı bir oyuncu ilk taksit gününü (14) atlatabilmeli, hiçbir şey yapmayan
## oyuncu iflas etmeli ve hiçbir oyun yolunda değişmezler (invariant) bozulmamalı.

const DAYS := 14
const SEEDS: Array[int] = [1, 2, 3, 4, 5]
const LOW_CASH := 6000
## Mağaza rafında tutulmak istenen adet (ürün başına).
const STORE_STOCK := 4
const LOAN_AMOUNT := 10000


## Mantıklı oyuncu: bütün teklifleri kabul eder, işçileri güçlü yanlarına koyar,
## gün içinde siparişler ve mağaza için üretir.
func _play_sensible(session: GameSession, days: int) -> void:
	session.workers.assign(&"emre", &"cutting")
	session.workers.assign(&"fatma", &"sanding")
	session.workers.assign(&"hasan_usta", &"assembly")
	session.workers.assign(&"murat", &"painting")
	for day in days:
		if session.is_over:
			return
		_resolve_story(session)
		for offer in session.economy.offers.duplicate():
			session.economy.accept(offer.id)
		# Kasa azalınca malzeme alabilmek için kredi çeker (kasa eksiye inemez).
		if session.economy.money < LOW_CASH:
			session.take_loan(LOAN_AMOUNT)
		session.start_day()
		while session.time.phase == TimeSystem.Phase.WORKDAY and not session.is_over:
			if session.time.minute_of_day % 30 == 0:
				_release_for_demand(session)
			session.tick_minute()
			_check_invariants(session)
		_resolve_story(session)
		if session.is_over:
			return
		session.advance_day()


## Hikaye kartlarında oyunu bitirmeyen ilk seçilebilir seçeneği seçer.
func _resolve_story(session: GameSession) -> void:
	while session.story.has_pending() and not session.is_over:
		var event := session.story.current()
		var pick := -1
		for index in event.choices.size():
			var choice := event.choices[index]
			if not session.is_choice_available(choice):
				continue
			if pick < 0:
				pick = index
			var ends := choice.effects.any(
				func(e: StoryEffectDef) -> bool: return e.type == "end_game"
			)
			if not ends:
				pick = index
				break
		session.choose(pick)


func _release_for_demand(session: GameSession) -> void:
	for product_id in session.data.products:
		var needed := session.economy.demand_for(product_id) + STORE_STOCK
		var have := (
			session.production.finished_count(product_id)
			+ _in_production(session, product_id)
			+ session.retail.shelf_count(product_id)
		)
		# Hatalılara karşı küçük bir pay.
		var target := needed + ceili(needed * 0.25)
		while have < target and session.can_release(product_id):
			session.release_product(product_id)
			have += 1


func _in_production(session: GameSession, product_id: StringName) -> int:
	var total := 0
	for station in session.production.stations.values():
		if station.current != null and station.current.product.id == product_id:
			total += 1
		for job in station.queue:
			if job.product.id == product_id:
				total += 1
	return total


func _play_idle(session: GameSession, days: int) -> void:
	for day in days:
		if session.is_over:
			return
		session.time.start_workday()
		while session.time.phase == TimeSystem.Phase.WORKDAY:
			session.tick_minute()
		if session.is_over:
			return
		session.time.next_day()


func _check_invariants(session: GameSession) -> void:
	var economy := session.economy
	assert_true(economy.money >= -session.data.config.credit_limit, "Kasa kredi sınırının altında")
	for station in session.production.stations.values():
		assert_true(station.progress >= 0.0, "Negatif ilerleme")
		if station.current == null:
			assert_eq(station.progress, 0.0, "Boş istasyonda ilerleme kalmış")
	for order in economy.accepted:
		assert_true(order.delivered <= order.definition.quantity, "Fazla teslimat")


func test_sensible_player_survives_first_installment() -> void:
	for seed_value in SEEDS:
		var session := GameSession.new(seed_value, GameData.load_from(GameData.DEFAULT_ROOT))
		_play_sensible(session, DAYS)
		assert_false(
			session.is_over,
			"Tohum %d: ilk taksit atlatılamadı (son: %s)" % [seed_value, session.ending_id]
		)
		assert_eq(session.time.day, DAYS + 1)


func test_idle_player_goes_bankrupt() -> void:
	var session := GameSession.new(1, GameData.load_from(GameData.DEFAULT_ROOT))
	watch_signals(session)
	_play_idle(session, DAYS)
	assert_true(session.is_over)
	assert_eq(session.ending_id, GameSession.ENDING_BANKRUPT)
	assert_lte(session.last_report.day, 14)
	assert_signal_emitted(session, "game_over")


func test_sensible_player_completes_most_orders() -> void:
	var session := GameSession.new(3, GameData.load_from(GameData.DEFAULT_ROOT))
	_play_sensible(session, DAYS)
	var completed := session.economy.completed.size()
	var failed := session.economy.failed.size()
	gut.p("Tamamlanan: %d, kaçan: %d, kasa: %d" % [completed, failed, session.economy.money])
	assert_gt(completed, failed)


func test_same_seed_same_week() -> void:
	var first := GameSession.new(11, GameData.load_from(GameData.DEFAULT_ROOT))
	var second := GameSession.new(11, GameData.load_from(GameData.DEFAULT_ROOT))
	_play_sensible(first, DAYS)
	_play_sensible(second, DAYS)
	assert_eq(first.economy.money, second.economy.money)
	assert_eq(first.production.rejected.size(), second.production.rejected.size())
