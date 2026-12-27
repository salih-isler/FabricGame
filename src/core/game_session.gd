class_name GameSession
extends RefCounted
## Bir oyunun bütün durumu: sistemlerin sahibidir, her oyun dakikasında onları sırayla işletir,
## gün geçişlerini (sabah açılışı, gün sonu kapanışı) ve hikaye seçimlerinin sonuçlarını yönetir.
## Node değildir; testlerde sahne olmadan oluşturulabilir.

## Gün kapandı: teslimat, maaş ve taksit işlendi.
signal day_closed(report: DayReport)
signal upgrade_bought(upgrade_id: StringName)
signal machine_bought(placement: MachinePlacement)
signal stage_advanced(stage: int)
## Depo ya da teslimat kapasitesi değişti.
signal capacities_changed
## Adaylar sabırları tükenip rakibe gitti.
signal candidates_lost(names: Array[String])
## Oyun bitti; ending_id data/endings içindeki sonu gösterir. report gün sonu bitişlerinde var.
signal game_over(ending_id: StringName, report: DayReport)

const ENDING_BANKRUPT := &"bankrupt"
## İşten çıkarmada diğerlerinin moral kaybı.
const FIRING_MORALE_PENALTY := 4
## Sözü verilen yan hak kaldırılınca moral kaybı.
const BROKEN_PROMISE_MORALE := 15
## Bu eklenti (kart basma saati) gevşek işçiyi gözetim altına alır.
const SUPERVISION_UPGRADE := &"time_clock"
## 9. gün Murat'ın rakiple görüşmesi görmezden gelindiyse konan bayrak.
const RIVAL_FLAG := &"murat_sizdiriyor"

var seed_value: int
var rng := RandomNumberGenerator.new()
var data: GameData
var time: TimeSystem
var production: ProductionSystem
var workers: WorkerSystem
var economy: EconomySystem
var retail: RetailSystem
var bank: BankSystem
var effects: EffectSystem
var knowledge: KnowledgeSystem
var story: StorySystem
var facility: FacilitySystem
var managers: ManagerSystem
var hiring: HiringSystem
## Gün sonunda teslim edilebilecek en fazla ürün.
var delivery_capacity: int = -1
## Satın alınmış eklentiler.
var owned_upgrades: Array[StringName] = []
var is_over := false
var ending_id: StringName = &""
var last_report: DayReport


## p_data verilmezse data/ klasöründeki varsayılan veriler kullanılır.
func _init(p_seed: int, p_data: GameData = null) -> void:
	seed_value = p_seed
	rng.seed = p_seed
	data = p_data if p_data != null else GameData.load_default()
	time = TimeSystem.new(data.config.work_start, data.config.work_end)
	facility = FacilitySystem.new(data)
	production = ProductionSystem.new(data)
	var station_ids: Array[StringName] = []
	station_ids.assign(production.stations.keys())
	workers = WorkerSystem.new(data, station_ids)
	production.workers = workers
	production.transport = TransportSystem.new(data, facility, workers)
	workers.worker_removed.connect(_on_worker_removed)
	effects = EffectSystem.new()
	workers.effects = effects
	production.rng.seed = rng.randi()
	knowledge = KnowledgeSystem.new(data, workers, rng.randi())
	economy = EconomySystem.new(data)
	story = StorySystem.new(data)
	managers = ManagerSystem.new(effects)
	hiring = HiringSystem.new(data, rng.randi())
	economy.rng.seed = rng.randi()
	retail = RetailSystem.new(data)
	bank = BankSystem.new(data)
	retail.rng.seed = rng.randi()
	facility.machine_placed.connect(_on_machine_placed)
	refresh_capacities()
	time.day_ended.connect(_on_day_ended)
	time.phase_changed.connect(_on_phase_changed)
	_open_morning()


## Bir oyun dakikası. Yeni sistemler eklendikçe burada sırayla çağrılır.
func tick_minute() -> void:
	if is_over:
		return
	if time.advance_minute():
		production.tick_minute()
		retail.tick_minute(production, economy, facility.stage, time.day)
		workers.tick_minute(production)
		knowledge.observe_minute(production, time.minute_of_day)


## Bekleyen hikaye kartı varken gün başlatılamaz.
func can_start_day() -> bool:
	return not is_over and time.phase == TimeSystem.Phase.MORNING and not story.has_pending()


func start_day() -> bool:
	return can_start_day() and time.start_workday()


## Bekleyen hikaye kartı varken sonraki güne geçilemez.
func can_advance_day() -> bool:
	return not is_over and time.phase == TimeSystem.Phase.DAY_END and not story.has_pending()


func advance_day() -> bool:
	return can_advance_day() and time.next_day()


## Ürünü üretime alır: malzemesi ödenir, reçetenin ilk istasyonuna girer.
func release_product(product_id: StringName) -> ProductionJob:
	if not can_release(product_id):
		return null
	economy.pay_materials(data.products[product_id])
	return production.release(product_id)


func can_release(product_id: StringName) -> bool:
	if is_over or not production.can_produce(product_id):
		return false
	return economy.can_afford(data.products[product_id].material_cost)


func can_buy_upgrade(upgrade_id: StringName) -> bool:
	if is_over or not data.upgrades.has(upgrade_id) or upgrade_id in owned_upgrades:
		return false
	var upgrade := data.upgrades[upgrade_id]
	if time.day < upgrade.unlock_day or facility.stage < upgrade.stage:
		return false
	return economy.money >= upgrade.price


func buy_upgrade(upgrade_id: StringName) -> bool:
	if not can_buy_upgrade(upgrade_id):
		return false
	var upgrade := data.upgrades[upgrade_id]
	economy.spend_investment(upgrade.price)
	owned_upgrades.append(upgrade_id)
	_apply_upgrade(upgrade)
	refresh_capacities()
	upgrade_bought.emit(upgrade_id)
	return true


## Makine satın alıp hücreye yerleştirir (görev 3.1). Sorun varsa açıklaması döner, yoksa "".
func machine_problem(type_id: StringName, cell: Vector2i) -> String:
	if is_over:
		return "Oyun bitti"
	var problem := facility.placement_problem(type_id, cell)
	if problem != "":
		return problem
	if economy.money < data.stations[type_id].price:
		return "Kasada yeterli para yok"
	return ""


func buy_machine(type_id: StringName, cell: Vector2i) -> MachinePlacement:
	if machine_problem(type_id, cell) != "":
		return null
	economy.spend_investment(data.stations[type_id].price)
	var placement := facility.place(type_id, cell)
	machine_bought.emit(placement)
	return placement


## Makineyi satın alıp depoya koyar; sağdaki slottan sürüklenerek yerleştirilir.
func purchase_machine(type_id: StringName) -> bool:
	if is_over or not data.stations.has(type_id) or not facility.is_unlocked(type_id):
		return false
	var price := data.stations[type_id].price
	if economy.money < price:
		return false
	economy.spend_investment(price)
	facility.add_to_inventory(type_id)
	return true


## Depodaki makineyi hücreye kurar. Sorun varsa null (makine depoda kalır).
func place_from_inventory(type_id: StringName, cell: Vector2i) -> MachinePlacement:
	if is_over or type_id not in facility.inventory:
		return null
	if facility.placement_problem(type_id, cell) != "":
		return null
	facility.take_from_inventory(type_id)
	var placement := facility.place(type_id, cell)
	machine_bought.emit(placement)
	return placement


## Kurulu makineyi başka hücreye taşır; orada makine varsa ikisi yer değiştirir. Bedelsizdir.
func move_machine(instance_id: StringName, cell: Vector2i) -> bool:
	return not is_over and facility.move(instance_id, cell)


func can_advance_stage() -> bool:
	var target := facility.next_stage()
	return not is_over and target != null and economy.money >= target.price


## Atölyeyi bir sonraki büyüme aşamasına genişletir (görev 3.5).
func advance_stage() -> bool:
	if not can_advance_stage():
		return false
	economy.spend_investment(facility.next_stage().price)
	facility.advance_stage()
	refresh_capacities()
	stage_advanced.emit(facility.stage)
	return true


## Depo ve teslimat kapasitelerini veri, aşama ve alınmış eklentilerden yeniden hesaplar.
func refresh_capacities() -> void:
	var storage := data.config.storage_base
	var delivery := data.config.delivery_base
	for upgrade_id in owned_upgrades:
		if data.upgrades.has(upgrade_id):
			storage += data.upgrades[upgrade_id].storage
			delivery += data.upgrades[upgrade_id].delivery
	production.storage_capacity = storage
	delivery_capacity = delivery
	capacities_changed.emit()


func _upgrade_extra_offers() -> int:
	var total := 0
	for upgrade_id in owned_upgrades:
		if data.upgrades.has(upgrade_id):
			total += data.upgrades[upgrade_id].extra_offers
	return total


## Pazar fuara katılarak açılabilir mi?
func can_open_market(market_id: StringName) -> bool:
	if is_over or not data.markets.has(market_id) or economy.is_market_open(market_id):
		return false
	var market := data.markets[market_id]
	return facility.stage >= market.unlock_stage and economy.money >= market.entry_cost


## Fuara katılır: pazar açılır, sonraki sabahlardan itibaren oradan teklif gelir.
func open_market(market_id: StringName) -> bool:
	if not can_open_market(market_id):
		return false
	economy.spend_investment(data.markets[market_id].entry_cost)
	economy.open_market(market_id)
	return true


func can_hire_salesperson() -> bool:
	return (
		not is_over
		and not retail.has_salesperson
		and data.config.retail_salesperson_wage > 0
		and time.day >= data.config.retail_salesperson_unlock_day
	)


## Mağaza tezgahına satış görevlisi alır (günlük maaşı gün sonunda ödenir).
func hire_salesperson() -> bool:
	if not can_hire_salesperson():
		return false
	retail.hire_salesperson()
	return true


## Oyuncu kredi çeker: para hemen kasaya girer.
func take_loan(amount: int) -> bool:
	if is_over or bank.borrow(amount, facility.stage) == null:
		return false
	economy.receive_loan(amount)
	return true


## Günün toplam maaş ve yan hak gideri.
func payroll() -> int:
	return workers.payroll(data.perks) + managers.payroll(data.perks) + retail.payroll()


## Adayın referansını arar: küçük bir bedel karşılığında özgeçmişin arkasındaki gerçek açılır.
func call_reference(candidate_id: StringName) -> bool:
	if is_over or candidate_id in hiring.referenced or not data.candidates.has(candidate_id):
		return false
	if economy.money < HiringSystem.REFERENCE_COST:
		return false
	economy.adjust_money(-HiringSystem.REFERENCE_COST)
	hiring.mark_referenced(candidate_id)
	return true


## Teklif verir; kabul edilirse işe alır (işçi ya da yönetici).
func make_offer(
	candidate_id: StringName, wage: int, perks: Array[StringName]
) -> HiringSystem.Result:
	if is_over:
		return HiringSystem.Result.UNAVAILABLE
	var result := hiring.evaluate_offer(candidate_id, wage, perks)
	if result != HiringSystem.Result.ACCEPTED:
		return result
	var candidate := data.candidates[candidate_id]
	hiring.close(candidate_id)
	var perk_morale := 0
	for perk in perks:
		if data.perks.has(perk):
			perk_morale += data.perks[perk].morale
	if candidate.is_manager():
		managers.hire(candidate, data.manager_classes[candidate.role], wage, time.day, perks)
		_refresh_observation()
	else:
		var worker := workers.add_worker(candidate.worker, wage, perks)
		worker.change_morale(perk_morale)
		knowledge.add_worker(worker)
	return result


## İşten çıkarır. Diğerlerinin morali biraz düşer.
func fire_worker(worker_id: StringName) -> void:
	if not workers.workers.has(worker_id):
		return
	workers.remove_worker(worker_id)
	workers.change_morale_all(-FIRING_MORALE_PENALTY)


func fire_manager(manager_id: StringName) -> void:
	managers.remove(manager_id, "İşten çıkarıldı")
	_refresh_observation()


## Söz verilen yan hakkı kaldırır: işçinin morali çok düşer, yönetici istifa eder.
func revoke_perk(person_id: StringName, perk: StringName) -> void:
	if workers.workers.has(person_id):
		var worker := workers.workers[person_id]
		if perk in worker.perks:
			worker.perks.erase(perk)
			worker.change_morale(-BROKEN_PROMISE_MORALE)
			workers.condition_changed.emit(person_id)
		return
	var manager := managers.get_manager(person_id)
	if manager != null and perk in manager.perks:
		managers.remove(person_id, "Söz verilen yan hak kaldırıldı, istifa etti")
		_refresh_observation()


## Mevcut hikaye kartında seçeneğin seçilebilir olup olmadığı.
func is_choice_available(choice: EventDef.Choice) -> bool:
	return story.is_choice_available(choice, story_context())


## Mevcut kartı seçilen seçenekle kapatır ve sonuçlarını uygular.
func choose(choice_index: int) -> EventDef.Choice:
	var event := story.current()
	if event == null or choice_index < 0 or choice_index >= event.choices.size():
		return null
	if not is_choice_available(event.choices[choice_index]):
		return null
	var choice := story.resolve_current(choice_index)
	for effect in choice.effects:
		apply_story_effect(effect)
	return choice


func apply_story_effect(effect: StoryEffectDef) -> void:
	match effect.type:
		"money":
			economy.adjust_money(effect.amount)
		"morale":
			if effect.target == &"":
				workers.change_morale_all(effect.amount)
			elif workers.workers.has(effect.target):
				workers.workers[effect.target].change_morale(effect.amount)
				workers.condition_changed.emit(effect.target)
		"effect":
			effects.add(effect.timed_effect)
		"flag":
			story.set_flag(effect.flag)
		"accept_order":
			economy.accept(effect.order_id)
		"station_downtime":
			production.break_station(effect.station_id, effect.minutes)
		"reveal":
			knowledge.reveal(effect.worker_id, effect.stat, effect.width)
		"end_game":
			finish(effect.ending_id, last_report)
		"reputation":
			economy.change_reputation(effect.amount)


## Oyunu verilen sonla bitirir.
func finish(p_ending_id: StringName, report: DayReport) -> void:
	if is_over:
		return
	is_over = true
	ending_id = p_ending_id
	game_over.emit(p_ending_id, report)


func _apply_upgrade(upgrade: UpgradeDef) -> void:
	_refresh_observation()
	for stat in upgrade.reveal:
		knowledge.reveal_all(stat, upgrade.reveal[stat])


## İzlemenin bilgi çarpanı: eklentiler ve ustabaşıların raporu.
func _refresh_observation() -> void:
	var factor := managers.observation_multiplier() if managers != null else 1.0
	for upgrade_id in owned_upgrades:
		if data.upgrades.has(upgrade_id):
			factor *= data.upgrades[upgrade_id].observation_multiplier
	knowledge.observation_multiplier = factor
	# Gözlemci yönetici (ustabaşı vb.) ya da kart basma saati varsa gevşek işçi yavaşlamaz.
	workers.supervised = factor > 1.0 or SUPERVISION_UPGRADE in owned_upgrades


## Oyuncunun seçili tuttuğu işçi (görüntü katmanı bildirir): izlenen işçi gevşemez.
func set_watched_worker(worker_id: StringName) -> void:
	workers.watched_worker = worker_id


## Rakiple konuşan işçi hâlâ fabrikadaysa ve oyuncu bunu görmezden geldiyse rakip her sabah bir
## teklifi kapar.
func rival_steals_offers() -> bool:
	if not story.has_flag(RIVAL_FLAG):
		return false
	for worker in workers.worker_list():
		if WorkerSystem.TRAIT_TALKS_TO_RIVAL in worker.definition.traits:
			return true
	return false


## Hikaye koşulları için anlık durum.
func story_context() -> StoryContext:
	var context := StoryContext.new()
	context.flags = story.flags
	context.rejected = production.rejected.size()
	context.money = economy.money
	context.stage = facility.stage
	context.originals = workers.original_count()
	context.morale = workers.average_morale()
	context.reputation = economy.reputation
	return context


func _open_morning() -> void:
	economy.open_day(time.day, story_context())
	if time.day >= data.config.orders_from_day and economy != null:
		economy.add_offers(
			OrderGenerator.generate(
				data,
				time.day,
				facility.stage,
				economy.reputation,
				(
					managers.extra_offers()
					+ _upgrade_extra_offers()
					- (1 if rival_steals_offers() else 0)
				),
				managers.overpromises(),
				economy.open_markets,
				economy.rates,
				economy.rng
			)
		)
	story.check(time.day, EventDef.WHEN_MORNING, story_context())


func _on_worker_removed(worker_id: StringName) -> void:
	production.transport.cancel(worker_id, production)


func _on_machine_placed(placement: MachinePlacement) -> void:
	production.add_station(placement.instance_id, placement.type_id)
	workers.add_station(placement.instance_id, placement.type_id)


func _on_day_ended(day: int) -> void:
	var theft := managers.end_day()
	if theft > 0:
		economy.adjust_money(-theft)
	last_report = economy.close_day(
		day, production, payroll(), delivery_capacity, bank, facility.stage
	)
	last_report.retail_sold = retail.sold_today.duplicate()
	last_report.retail_missed = retail.missed_today.duplicate()
	economy.move_rates()
	var lost := hiring.expire(day)
	if not lost.is_empty():
		var names: Array[String] = []
		for candidate in lost:
			names.append(candidate.worker.display_name)
		candidates_lost.emit(names)
	workers.end_day()
	effects.end_day()
	day_closed.emit(last_report)
	if last_report.bankrupt:
		finish(ENDING_BANKRUPT, last_report)
		return
	story.check(day, EventDef.WHEN_EVENING, story_context())


func _on_phase_changed(phase: TimeSystem.Phase) -> void:
	if phase == TimeSystem.Phase.MORNING:
		time.work_end = data.config.work_end + managers.work_minutes_bonus()
		workers.start_day()
		retail.start_day()
		_open_morning()
