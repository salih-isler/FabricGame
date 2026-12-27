extends GutTest
## Uzun oyunun dengesi: büyüme botu sekiz hafta oynar. Bot sıradan ama tutarlı bir oyuncudur:
## kapasitesine sığan teklifleri alır, siparişler ve mağaza için üretir, kasa azalınca kredi
## çeker, taksit parasını ayırır, darboğaz makineden ek alır, boş tezgahlara işçi tutar, parası
## yettikçe eklenti ve büyüme alır. Beklenti: çoğu tohumda sekiz hafta iflas edilmez.

const DAYS := 56
const LOW_CASH := 6000
const LOAN_AMOUNT := 10000
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6]
const WEEK_SIM := preload("res://tests/integration/test_week_simulation.gd")
## Yatırımdan sonra kasada en az bu kadar (taksit payına ek) kalsın.
const SAFETY := 4000
## Bot ilk taksiti (14. gün) ödemeden yatırım yapmaz. Daha erken makine ve işçi alan bot, ek maaş
## yüzünden 5-7. haftalarda sık batar (12 tohumda 7 ayakta, beklerse 11): açık denge konusu.
const INVEST_AFTER_DAY := 14
## İş günü dakikası; hatalılar için %30 pay.
const DAY_MINUTES := 600
const DEFECT_MARGIN := 1.3
## Aynı anda üretimde tutulacak en fazla iş (istasyon başına).
const WIP_PER_STATION := 2

var _week: GutTest


func before_all() -> void:
	_week = WEEK_SIM.new()


func after_all() -> void:
	_week.free()


## İlk haftayı izlemiş oyuncunun dizilişi: en hızlı Emre en uzun adıma (montaj), dikkatli ve
## başkasının hatasını düzelten Hasan Usta hattın sonuna (boya).
func _play_growth(session: GameSession) -> Dictionary:
	session.workers.assign(&"murat", &"cutting")
	session.workers.assign(&"fatma", &"sanding")
	session.workers.assign(&"emre", &"assembly")
	session.workers.assign(&"hasan_usta", &"painting")
	var log := {"low_money": session.economy.money, "machines": 0, "hired": 0, "stage_days": []}
	for day in DAYS:
		if session.is_over:
			break
		_resolve_story(session)
		if session.is_over:
			break
		if session.economy.money < LOW_CASH:
			session.take_loan(LOAN_AMOUNT)
		_accept_within_capacity(session)
		_invest(session, log)
		_staff(session, log)
		session.start_day()
		while session.time.phase == TimeSystem.Phase.WORKDAY and not session.is_over:
			if session.time.minute_of_day % 30 == 0:
				_release_by_due(session)
			session.tick_minute()
			log.low_money = mini(log.low_money, session.economy.money)
		_resolve_story(session)
		if session.is_over:
			break
		session.advance_day()
	return log


## Oyunu bitirmeyen (son ve satış dışı) ilk seçeneği seçer; son kartında tek seçenek vardır.
func _resolve_story(session: GameSession) -> void:
	_week._resolve_story(session)


## Teklifleri teslim tarihine göre sıralar; kabul edilmiş işlerle birlikte istasyon türü başına
## yük, teslim gününe kadarki dakikaya sığıyorsa alır.
func _accept_within_capacity(session: GameSession) -> void:
	var offers := session.economy.offers.duplicate()
	offers.sort_custom(func(a: OrderDef, b: OrderDef) -> bool: return a.due_day < b.due_day)
	for offer: OrderDef in offers:
		if not session.production.can_produce(offer.product_id):
			continue
		var load := _load_by_type(session, offer)
		var days := maxi(offer.due_day - session.time.day + 1, 1)
		var fits := true
		for type_id in load:
			var capacity := session.production.stations_of_type(type_id).size() * DAY_MINUTES * days
			if load[type_id] > capacity:
				fits = false
		if fits:
			session.economy.accept(offer.id)


func _load_by_type(session: GameSession, extra: OrderDef) -> Dictionary[StringName, float]:
	var load: Dictionary[StringName, float] = {}
	var orders: Array[Array] = [[extra, extra.quantity]]
	for order in session.economy.accepted:
		orders.append([order.definition, order.remaining()])
	for item in orders:
		var definition: OrderDef = item[0]
		for step in session.data.products[definition.product_id].steps:
			var minutes: float = step.minutes * item[1] * DEFECT_MARGIN
			load[step.station_id] = load.get(step.station_id, 0.0) + minutes
	return load


## En yakın teslimli siparişten başlayarak, üretimdeki iş sınırını aşmadan ürün çıkarır.
func _release_by_due(session: GameSession) -> void:
	var limit := session.production.stations.size() * WIP_PER_STATION
	var orders := session.economy.accepted.duplicate()
	orders.sort_custom(
		func(a: OrderState, b: OrderState) -> bool:
			return a.definition.due_day < b.definition.due_day
	)
	var covered: Dictionary[StringName, int] = {}
	for order: OrderState in orders:
		var product_id := order.definition.product_id
		if not covered.has(product_id):
			covered[product_id] = (
				session.production.finished_count(product_id)
				+ _week._in_production(session, product_id)
			)
		var want := order.remaining() + ceili(order.remaining() * 0.2)
		while covered[product_id] < want:
			if _wip(session) >= limit or not session.can_release(product_id):
				return
			session.release_product(product_id)
			covered[product_id] += 1
		covered[product_id] -= want
	_release_for_store(session, limit)


## Mağaza için: rafta + depoda + yolda, müşteri ilgisi kadar ürün olsun.
func _release_for_store(session: GameSession, limit: int) -> void:
	var wanted := session.retail.wanted_products(session.facility.stage)
	for product_id in IdSort.sorted(wanted.keys()):
		var have := (
			session.production.finished_count(product_id)
			- session.economy.demand_for(product_id)
			+ session.production.in_production_count(product_id)
			+ session.retail.shelf_count(product_id)
			+ session.retail.carrier_load.count(product_id)
		)
		while (
			have < wanted[product_id] and _wip(session) < limit and session.can_release(product_id)
		):
			session.release_product(product_id)
			have += 1


func _wip(session: GameSession) -> int:
	var total := 0
	for station in session.production.stations.values():
		total += station.queue.size() + (1 if station.current != null else 0)
	return total


func _next_installment(session: GameSession) -> int:
	var best_day := 1 << 30
	var amount := 0
	var installments: Dictionary = session.data.config.debt_installments
	for day in installments:
		if day >= session.time.day and day < best_day:
			best_day = day
			amount = installments[day]
	return amount


## Taksit parası gün gün biriktirilir: teslimine bir hafta kala sıfırdan başlayıp taksit gününe
## doğru tamamına çıkar.
func _spare(session: GameSession) -> int:
	var due := _next_installment_day(session)
	var share := clampf(1.0 - float(due - session.time.day) / 7.0, 0.0, 1.0)
	return session.economy.money - roundi(_next_installment(session) * share) - SAFETY


func _next_installment_day(session: GameSession) -> int:
	var best_day := 1 << 30
	for day: int in session.data.config.debt_installments:
		if day >= session.time.day:
			best_day = mini(best_day, day)
	return best_day


func _invest(session: GameSession, log: Dictionary) -> void:
	if session.time.day <= INVEST_AFTER_DAY:
		return
	var next := session.facility.next_stage()
	if next != null and _spare(session) >= next.price:
		session.advance_stage()
		log.stage_days.append(session.time.day)
	for upgrade_id in IdSort.sorted(session.data.upgrades.keys()):
		var upgrade: UpgradeDef = session.data.upgrades[upgrade_id]
		if _spare(session) >= upgrade.price and session.can_buy_upgrade(upgrade_id):
			session.buy_upgrade(upgrade_id)
	var bottleneck := _bottleneck(session)
	if bottleneck == &"":
		return
	var price: int = session.data.stations[bottleneck].price
	if _spare(session) < price + 8000 or not _someone_to_staff(session):
		return
	for cell in session.facility.free_cells():
		if session.machine_problem(bottleneck, cell) == "":
			if session.buy_machine(bottleneck, cell) != null:
				log.machines += 1
			return


## Yeni makineyi çalıştıracak biri var mı: boşta işçi ya da açık bir işçi adayı.
func _someone_to_staff(session: GameSession) -> bool:
	for worker in session.workers.worker_list():
		if not worker.is_assigned():
			return true
	for candidate in session.hiring.open_candidates(session.time.day, session.facility.stage):
		if not candidate.is_manager():
			return true
	return false


## Kuyruğu en uzun istasyon türü (iş yoksa boş).
func _bottleneck(session: GameSession) -> StringName:
	var load: Dictionary[StringName, int] = {}
	for station in session.production.stations.values():
		var count: int = station.queue.size() + (1 if station.current != null else 0)
		load[station.type_id] = load.get(station.type_id, 0) + count
	var best := &""
	var best_load := 1
	for type_id in IdSort.sorted(load.keys()):
		var per_station: int = (
			load[type_id] / maxi(session.production.stations_of_type(type_id).size(), 1)
		)
		if per_station > best_load:
			best = type_id
			best_load = per_station
	return best


func _staff(session: GameSession, log: Dictionary) -> void:
	var empty := _empty_stations(session)
	for worker in session.workers.worker_list():
		if empty.is_empty():
			return
		if not worker.is_assigned():
			session.workers.assign(worker.definition.id, empty.pop_front())
	for candidate in session.hiring.open_candidates(session.time.day, session.facility.stage):
		if empty.is_empty():
			return
		if candidate.is_manager() or _spare(session) < candidate.expected_wage * 3:
			continue
		var result := session.make_offer(candidate.id, candidate.expected_wage, candidate.perks)
		if result == HiringSystem.Result.ACCEPTED:
			log.hired += 1
			session.workers.assign(candidate.worker.id, empty.pop_front())


func _empty_stations(session: GameSession) -> Array[StringName]:
	var empty: Array[StringName] = []
	for station_id in IdSort.sorted(session.production.stations.keys()):
		if session.workers.worker_at(station_id) == null:
			empty.append(station_id)
	return empty


func test_growth_player_survives_eight_weeks() -> void:
	var finished := 0
	for seed_value in SEEDS:
		var session := GameSession.new(seed_value, GameData.load_from(GameData.DEFAULT_ROOT))
		var log := _play_growth(session)
		(
			gut
			. p(
				(
					"Tohum %d: gün %d, son %s, kasa %d, en düşük %d, aşama %d %s, makine +%d, işçi +%d, itibar %d"
					% [
						seed_value,
						session.time.day,
						session.ending_id,
						session.economy.money,
						log.low_money,
						session.facility.stage,
						str(log.stage_days),
						log.machines,
						log.hired,
						session.economy.reputation,
					]
				)
			)
		)
		if not session.is_over:
			finished += 1
	assert_gte(finished, SEEDS.size() - 1, "Büyüyen oyuncu çoğu tohumda sekiz hafta batmamalı")
