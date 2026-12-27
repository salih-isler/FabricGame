extends GutTest
## Büyüme kaosu: parası bol rastgele bir oyuncu dört haftanın tamamını oynar ve oyunun her
## köşesine dokunur: makine alır, aşama atlar, eklenti alır, işe alır ve çıkarır, yöneticiler
## tutar, yan hak geri alır, fuara katılır, kaydedip yükler. Motor hatası çıkmamalı, değişmezler
## bozulmamalı ve parası bol oyuncu batmamalı.

const SEEDS: Array[int] = [11, 22, 33, 44, 55]
const DAYS := 28
## Her sabah kasaya eklenen para: iflas olmasın, büyüme yolları denensin.
const ALLOWANCE := 1000000


func test_rich_random_player_plays_four_weeks() -> void:
	for seed_value in SEEDS:
		var data := GameData.load_from(GameData.DEFAULT_ROOT)
		var session := GameSession.new(seed_value, data)
		var dice := RandomNumberGenerator.new()
		dice.seed = seed_value * 104729
		var touched := {}
		for day in DAYS:
			if session.is_over:
				break
			session = _play_day(session, dice, data, touched)
		# Uzun oyun: hikaye kapalıyken oyun yalnız iflasla biter; parası bol oyuncu batmaz.
		assert_false(
			session.is_over,
			"Tohum %d: parası bol oyuncu batmamalı (%s)" % [seed_value, session.ending_id]
		)
		gut.p(
			(
				"Tohum %d: gün %d, son %s, %s"
				% [seed_value, session.time.day, session.ending_id, str(touched.keys())]
			)
		)
		for action in ["machine", "stage", "hire"]:
			assert_true(touched.has(action), "Tohum %d: %s hiç denenmedi" % [seed_value, action])


func _play_day(
	session: GameSession, dice: RandomNumberGenerator, data: GameData, touched: Dictionary
) -> GameSession:
	_resolve(session, dice, true)
	if session.is_over:
		return session
	session.economy.adjust_money(ALLOWANCE)
	for offer in session.economy.offers.duplicate():
		if dice.randf() < 0.6:
			session.economy.accept(offer.id)
	_grow(session, dice, touched)
	_people(session, dice, touched)
	_assign(session, dice)
	if dice.randf() < 0.3:
		session = SaveSystem.from_dict(
			JSON.parse_string(JSON.stringify(SaveSystem.to_dict(session))), data
		)
		touched["save"] = true
	session.start_day()
	var products := IdSort.sorted(data.products.keys())
	while session.time.phase == TimeSystem.Phase.WORKDAY and not session.is_over:
		if dice.randf() < 0.08:
			session.release_product(products[dice.randi() % products.size()])
		if dice.randf() < 0.002:
			_assign(session, dice)
		if dice.randf() < 0.01:
			session.set_watched_worker(_random_worker(session, dice))
		session.tick_minute()
	_check(session)
	_resolve(session, dice, false)
	if not session.is_over:
		session.advance_day()
	return session


## Kartlarda rastgele seçer; oyunu erken bitiren seçenekler (satış) sabahları seçilmez ki
## dört hafta oynansın.
func _resolve(session: GameSession, dice: RandomNumberGenerator, avoid_endings: bool) -> void:
	var guard := 0
	while session.story.has_pending() and not session.is_over and guard < 20:
		guard += 1
		var event := session.story.current()
		var available: Array[int] = []
		var safe: Array[int] = []
		for index in event.choices.size():
			var choice := event.choices[index]
			if not session.is_choice_available(choice):
				continue
			available.append(index)
			if not choice.effects.any(_ends_game):
				safe.append(index)
		if available.is_empty():
			fail_test("%s: hiç seçilebilir seçenek yok" % event.id)
			return
		var pool := safe if avoid_endings and not safe.is_empty() else available
		session.choose(pool[dice.randi() % pool.size()])


static func _ends_game(effect: StoryEffectDef) -> bool:
	return effect.type == "end_game"


func _grow(session: GameSession, dice: RandomNumberGenerator, touched: Dictionary) -> void:
	if dice.randf() < 0.4 and session.advance_stage():
		touched["stage"] = true
	for upgrade in session.data.upgrade_list():
		if dice.randf() < 0.3 and session.buy_upgrade(upgrade.id):
			touched["upgrade"] = true
	for market in session.data.market_list():
		if dice.randf() < 0.3 and session.open_market(market.id):
			touched["market"] = true
	var types := IdSort.sorted(session.data.stations.keys())
	for attempt in 2:
		var type_id: StringName = types[dice.randi() % types.size()]
		var cells := session.facility.free_cells()
		if cells.is_empty():
			break
		var cell := cells[dice.randi() % cells.size()]
		if session.buy_machine(type_id, cell) != null:
			touched["machine"] = true


func _people(session: GameSession, dice: RandomNumberGenerator, touched: Dictionary) -> void:
	for candidate in session.hiring.open_candidates(session.time.day, session.facility.stage):
		var roll := dice.randf()
		if roll < 0.15:
			session.call_reference(candidate.id)
		elif roll < 0.25:
			session.hiring.interview(candidate.id)
		elif roll < 0.6:
			var wage := roundi(candidate.expected_wage * dice.randf_range(0.7, 1.2))
			var perks: Array[StringName] = []
			if dice.randf() < 0.7:
				perks = candidate.perks.duplicate()
			if session.make_offer(candidate.id, wage, perks) == HiringSystem.Result.ACCEPTED:
				touched["hire"] = true
	if dice.randf() < 0.08 and session.workers.worker_list().size() > 2:
		session.fire_worker(_random_worker(session, dice))
		touched["fire"] = true
	if dice.randf() < 0.1 and not session.managers.managers.is_empty():
		var manager := session.managers.managers[dice.randi() % session.managers.managers.size()]
		if not manager.perks.is_empty():
			session.revoke_perk(manager.id(), manager.perks[0])
			touched["revoke"] = true
		elif dice.randf() < 0.5:
			session.fire_manager(manager.id())
			touched["fire_manager"] = true


func _assign(session: GameSession, dice: RandomNumberGenerator) -> void:
	var stations := IdSort.sorted(session.production.stations.keys())
	for worker in session.workers.worker_list():
		if dice.randf() < 0.6:
			session.workers.assign(worker.id(), stations[dice.randi() % stations.size()])


func _random_worker(session: GameSession, dice: RandomNumberGenerator) -> StringName:
	var list := session.workers.worker_list()
	return list[dice.randi() % list.size()].id() if not list.is_empty() else &""


func _check(session: GameSession) -> void:
	var assigned: Array[String] = []
	for worker in session.workers.worker_list():
		if worker.morale < 0.0 or worker.morale > 100.0:
			fail_test("Moral aralık dışında: %s %f" % [worker.id(), worker.morale])
		if worker.is_assigned():
			if not session.production.stations.has(worker.station_id):
				fail_test("Olmayan istasyona atanmış: %s" % worker.station_id)
			var place := "%s/%d" % [worker.station_id, worker.slot]
			if place in assigned:
				fail_test("İki işçi aynı yerde: %s" % place)
			if worker.slot >= session.workers.slot_count(worker.station_id):
				fail_test("Kapasite aşıldı: %s" % place)
			assigned.append(place)
		for stat in WorkerDef.STAT_KEYS:
			var estimate := session.knowledge.estimate(worker.id(), stat)
			if estimate.known and not estimate.contains(worker.definition.stat(stat)):
				fail_test("Tahmin gerçeği içermiyor: %s %s" % [worker.id(), stat])
	for placement in session.facility.placements:
		if not session.production.stations.has(placement.instance_id):
			fail_test("Yerleşen makine üretimde yok: %s" % placement.instance_id)
	for order in session.economy.accepted:
		if order.delivered > order.definition.quantity:
			fail_test("Fazla teslimat: %s" % order.id())
	if session.economy.reputation < 0 or session.economy.reputation > 100:
		fail_test("İtibar aralık dışında: %d" % session.economy.reputation)
