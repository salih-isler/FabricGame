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
## Oyun bitti; ending_id data/endings içindeki sonu gösterir. report gün sonu bitişlerinde var.
signal game_over(ending_id: StringName, report: DayReport)

const ENDING_BANKRUPT := &"bankrupt"

var seed_value: int
var rng := RandomNumberGenerator.new()
var data: GameData
var time: TimeSystem
var production: ProductionSystem
var workers: WorkerSystem
var economy: EconomySystem
var effects: EffectSystem
var knowledge: KnowledgeSystem
var story: StorySystem
var facility: FacilitySystem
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
	effects = EffectSystem.new()
	workers.effects = effects
	production.rng.seed = rng.randi()
	knowledge = KnowledgeSystem.new(data, workers, rng.randi())
	economy = EconomySystem.new(data)
	story = StorySystem.new(data)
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


## Mevcut hikaye kartında seçeneğin seçilebilir olup olmadığı.
func is_choice_available(choice: EventDef.Choice) -> bool:
	return story.is_choice_available(choice, production.rejected.size(), economy.money)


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


## Oyunu verilen sonla bitirir.
func finish(p_ending_id: StringName, report: DayReport) -> void:
	if is_over:
		return
	is_over = true
	ending_id = p_ending_id
	game_over.emit(p_ending_id, report)


func _apply_upgrade(upgrade: UpgradeDef) -> void:
	knowledge.observation_multiplier *= upgrade.observation_multiplier
	for stat in upgrade.reveal:
		knowledge.reveal_all(stat, upgrade.reveal[stat])


func _open_morning() -> void:
	economy.open_day(time.day, story.flags, production.rejected.size())
	story.check(time.day, EventDef.WHEN_MORNING, production.rejected.size(), economy.money)


func _on_machine_placed(placement: MachinePlacement) -> void:
	production.add_station(placement.instance_id, placement.type_id)
	workers.add_station(placement.instance_id)


func _on_day_ended(day: int) -> void:
	last_report = economy.close_day(day, production, workers, delivery_capacity)
	workers.end_day()
	effects.end_day()
	day_closed.emit(last_report)
	if last_report.installment > 0 and not last_report.installment_paid:
		finish(ENDING_BANKRUPT, last_report)
		return
	story.check(day, EventDef.WHEN_EVENING, production.rejected.size(), economy.money)


func _on_phase_changed(phase: TimeSystem.Phase) -> void:
	if phase == TimeSystem.Phase.MORNING:
		workers.start_day()
		_open_morning()
