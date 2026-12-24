extends GutTest
## Kaos testi: rastgele bir oyuncu (atar, üretir, kart seçer, eklenti alır, kaydedip yükler)
## birçok tohumla ilk haftayı oynar. Amaç hata avıdır: motor hatası çıkmamalı ve oyun
## değişmezleri (invariant) hiçbir yolda bozulmamalı.

const SEEDS: Array[int] = [101, 202, 303, 404, 505, 606, 707, 808]
const MAX_DAYS := 8


func test_random_player_never_breaks_invariants() -> void:
	for seed_value in SEEDS:
		var data := GameData.load_from(GameData.DEFAULT_ROOT)
		var session := GameSession.new(seed_value, data)
		var dice := RandomNumberGenerator.new()
		dice.seed = seed_value * 7919
		var days := 0
		while not session.is_over and days < MAX_DAYS:
			session = _play_day(session, dice, data)
			days += 1
		assert_true(session.is_over, "Tohum %d: hafta içinde bir sona ulaşmalı" % seed_value)
		assert_true(data.endings.has(session.ending_id), "Tohum %d: bilinmeyen son" % seed_value)


func _play_day(session: GameSession, dice: RandomNumberGenerator, data: GameData) -> GameSession:
	_resolve_randomly(session, dice)
	if session.is_over:
		return session
	for offer in session.economy.offers.duplicate():
		if dice.randf() < 0.7:
			session.economy.accept(offer.id)
	for upgrade in data.upgrade_list():
		if dice.randf() < 0.3:
			session.buy_upgrade(upgrade.id)
	_shuffle_assignments(session, dice)
	# Bazen kaydedip yüklenmiş oturumla devam et.
	if dice.randf() < 0.3:
		session = SaveSystem.from_dict(
			JSON.parse_string(JSON.stringify(SaveSystem.to_dict(session))), data
		)
	session.start_day()
	while session.time.phase == TimeSystem.Phase.WORKDAY and not session.is_over:
		if dice.randf() < 0.05:
			var products := IdSort.sorted(data.products.keys())
			session.release_product(products[dice.randi() % products.size()])
		if dice.randf() < 0.003:
			_shuffle_assignments(session, dice)
		if dice.randf() < 0.002:
			session.time.set_speed([0, 1, 2, 4][dice.randi() % 4])
			session.time.set_speed(1)
		session.tick_minute()
		_check(session)
	_resolve_randomly(session, dice)
	if not session.is_over:
		session.advance_day()
	return session


func _resolve_randomly(session: GameSession, dice: RandomNumberGenerator) -> void:
	var guard := 0
	while session.story.has_pending() and not session.is_over and guard < 20:
		guard += 1
		var event := session.story.current()
		var available: Array[int] = []
		for index in event.choices.size():
			if session.is_choice_available(event.choices[index]):
				available.append(index)
		if available.is_empty():
			fail_test("%s: hiç seçilebilir seçenek yok" % event.id)
			return
		session.choose(available[dice.randi() % available.size()])


func _shuffle_assignments(session: GameSession, dice: RandomNumberGenerator) -> void:
	var stations := IdSort.sorted(session.production.stations.keys())
	for worker in session.workers.worker_list():
		if dice.randf() < 0.5:
			session.workers.assign(worker.id(), stations[dice.randi() % stations.size()])
		elif dice.randf() < 0.2:
			session.workers.unassign(worker.id())


func _check(session: GameSession) -> void:
	var limit := -session.data.config.credit_limit
	# Hikaye sonuçları (tamir, yemek) krediyi aşabilir; malzeme alımı aşamaz. Alt sınır kontrolü
	# yalnız malzeme yoluyla düşmeyi yakalar.
	if session.economy.money < limit - 20000:
		fail_test("Kasa beklenmedik ölçüde düştü: %d" % session.economy.money)
	var assigned: Array[StringName] = []
	for worker in session.workers.worker_list():
		if worker.fatigue < 0.0 or worker.fatigue > 1.0:
			fail_test("Yorgunluk aralık dışında: %s %f" % [worker.id(), worker.fatigue])
		if worker.morale < 0.0 or worker.morale > 100.0:
			fail_test("Moral aralık dışında: %s %f" % [worker.id(), worker.morale])
		if worker.is_assigned():
			if worker.station_id in assigned:
				fail_test("İki işçi aynı istasyonda: %s" % worker.station_id)
			assigned.append(worker.station_id)
	for station in session.production.stations.values():
		if station.current == null and station.progress != 0.0:
			fail_test("Boş istasyonda ilerleme: %s" % station.id)
		if station.downtime_left < 0:
			fail_test("Negatif arıza süresi: %s" % station.id)
	for worker_id in session.knowledge.estimates:
		var truth_def := session.data.workers[worker_id]
		for stat in WorkerDef.STAT_KEYS:
			var estimate := session.knowledge.estimate(worker_id, stat)
			if estimate.known and not estimate.contains(truth_def.stat(stat)):
				fail_test("Tahmin gerçeği içermiyor: %s %s" % [worker_id, stat])
	for order in session.economy.accepted:
		if order.delivered > order.definition.quantity:
			fail_test("Fazla teslimat: %s" % order.id())
