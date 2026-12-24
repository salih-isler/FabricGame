class_name GameSession
extends RefCounted
## Bir oyunun bütün durumu: sistemlerin sahibidir, her oyun dakikasında onları sırayla işletir
## ve gün geçişlerini (sabah açılışı, gün sonu kapanışı) yönetir.
## Node değildir; testlerde sahne olmadan oluşturulabilir.

## Gün kapandı: teslimat, maaş ve taksit işlendi.
signal day_closed(report: DayReport)
signal upgrade_bought(upgrade_id: StringName)
## Oyun bitti (şimdilik yalnız iflas).
signal game_over(reason: StringName, report: DayReport)

const GAME_OVER_BANKRUPT := &"bankrupt"

var seed_value: int
var rng := RandomNumberGenerator.new()
var data: GameData
var time: TimeSystem
var production: ProductionSystem
var workers: WorkerSystem
var economy: EconomySystem
var effects: EffectSystem
var knowledge: KnowledgeSystem
## Satın alınmış eklentiler.
var owned_upgrades: Array[StringName] = []
var is_over := false
var last_report: DayReport


## p_data verilmezse data/ klasöründeki varsayılan veriler kullanılır.
func _init(p_seed: int, p_data: GameData = null) -> void:
	seed_value = p_seed
	rng.seed = p_seed
	data = p_data if p_data != null else GameData.load_default()
	time = TimeSystem.new(data.config.work_start, data.config.work_end)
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
	time.day_ended.connect(_on_day_ended)
	time.phase_changed.connect(_on_phase_changed)
	economy.open_day(time.day)


## Bir oyun dakikası. Yeni sistemler eklendikçe burada sırayla çağrılır.
func tick_minute() -> void:
	if is_over:
		return
	if time.advance_minute():
		production.tick_minute()
		workers.tick_minute(production)
		knowledge.observe_minute(production, time.minute_of_day)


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
	return time.day >= upgrade.unlock_day and economy.money >= upgrade.price


func buy_upgrade(upgrade_id: StringName) -> bool:
	if not can_buy_upgrade(upgrade_id):
		return false
	var upgrade := data.upgrades[upgrade_id]
	economy.spend_investment(upgrade.price)
	owned_upgrades.append(upgrade_id)
	_apply_upgrade(upgrade)
	upgrade_bought.emit(upgrade_id)
	return true


func _apply_upgrade(upgrade: UpgradeDef) -> void:
	knowledge.observation_multiplier *= upgrade.observation_multiplier
	for stat in upgrade.reveal:
		knowledge.reveal_all(stat, upgrade.reveal[stat])


func _on_day_ended(day: int) -> void:
	last_report = economy.close_day(day, production, workers)
	workers.end_day()
	effects.end_day()
	day_closed.emit(last_report)
	if last_report.installment > 0 and not last_report.installment_paid:
		is_over = true
		game_over.emit(GAME_OVER_BANKRUPT, last_report)


func _on_phase_changed(phase: TimeSystem.Phase) -> void:
	if phase == TimeSystem.Phase.MORNING:
		workers.start_day()
		economy.open_day(time.day)
