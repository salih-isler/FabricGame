class_name RetailSystem
extends RefCounted
## Fabrikanın yanındaki kendi perakende mağazamız. Taşıyıcı, biten ürünlerden açık siparişlerin
## ihtiyacından fazlasını elle mağaza rafına götürür. Mesai boyunca müşteriler gelir; her müşteri
## bir ürün ister: rafta varsa sabit satış fiyatından alır (para hemen kasaya), yoksa eli boş
## gider. Bütün sayılar data/config/game.json "retail" bölümündedir; rastgelelik tohumludur.

signal customer_served(product_id: StringName, price: int)
signal customer_missed(product_id: StringName)
## Taşıyıcı depodan ürünleri aldı ve mağazaya yola çıktı.
signal carrier_departed(products: Array[StringName])
## Taşıyıcı mağazaya vardı, ürünler rafa kondu.
signal carrier_delivered(products: Array[StringName])
## Taşıyıcı depoya döndü.
signal carrier_returned
signal shelf_changed
## Satış görevlisi işe alındı.
signal salesperson_changed

enum CarrierPhase { IDLE, TO_STORE, BACK }

var shelf: Dictionary[StringName, int] = {}
var carrier_phase := CarrierPhase.IDLE
var carrier_minutes_left := 0
var carrier_load: Array[StringName] = []
## Günün sayıları (gün sonu raporu için; sabah sıfırlanır).
var sold_today: Dictionary[StringName, int] = {}
var missed_today: Dictionary[StringName, int] = {}
var income_today := 0
## Tezgahta satış görevlisi var mı (sonradan işe alınır).
var has_salesperson := false
var rng := RandomNumberGenerator.new()
var _data: GameData
var _config: GameConfig
var _day_minutes: int


func _init(data: GameData) -> void:
	_data = data
	_config = data.config
	_day_minutes = maxi(1, _config.work_end - _config.work_start)


func shelf_total() -> int:
	var total := 0
	for product_id in shelf:
		total += shelf[product_id]
	return total


func shelf_count(product_id: StringName) -> int:
	return shelf.get(product_id, 0)


func shelf_space() -> int:
	return maxi(0, _config.retail_shelf_capacity - shelf_total() - carrier_load.size())


## Günlük taşıyıcı maaşı.
func payroll() -> int:
	var wage := _config.retail_carrier_wage
	if has_salesperson:
		wage += _config.retail_salesperson_wage
	return wage


func hire_salesperson() -> void:
	if has_salesperson:
		return
	has_salesperson = true
	salesperson_changed.emit()


## O gün beklenen müşteri: mağaza yeni açıldığı için az başlar, her birkaç günde bir kişi artarak
## en çok customers_per_day olur. Fabrika büyüdükçe her aşama customers_per_stage ekler; itibar
## bunu artırır ya da azaltır.
func expected_customers(reputation: int, day: int, stage: int = 1) -> float:
	var known := mini(
		_config.retail_customers_per_day,
		_config.retail_customers_start + floori((day - 1) / float(_config.retail_growth_every_days))
	)
	var bonus := floorf((reputation - 50) / float(_config.retail_reputation_step))
	var from_stage := _config.retail_customers_per_stage * (stage - 1)
	var expected := maxf(0.0, known + from_stage + bonus)
	if has_salesperson:
		expected *= 1.0 + _config.retail_salesperson_bonus
	return expected


## Bir mesai dakikası: önce taşıyıcı, sonra müşteri gelişi.
func tick_minute(
	production: ProductionSystem, economy: EconomySystem, stage: int, day: int
) -> void:
	_tick_carrier(production, economy)
	var chance := expected_customers(economy.reputation, day, stage) / _day_minutes
	if rng.randf() < chance:
		_serve_customer(economy, stage)


## Sabah: günün sayıları sıfırlanır.
func start_day() -> void:
	sold_today.clear()
	missed_today.clear()
	income_today = 0


## Depodan mağazaya taşınabilecek adet: açık siparişlerin ihtiyacından fazlası.
func spare_stock(
	production: ProductionSystem, economy: EconomySystem, product_id: StringName
) -> int:
	return maxi(0, production.finished_count(product_id) - economy.demand_for(product_id))


## Bu aşamada müşterinin isteyebileceği ürünler ve ağırlıkları.
func wanted_products(stage: int) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for product_id in IdSort.sorted(_config.retail_demand.keys()):
		var weight: int = _config.retail_demand[product_id]
		if weight > 0 and _data.products.has(product_id):
			if OrderGenerator.product_available(_data, product_id, stage):
				result[product_id] = weight
	return result


func _tick_carrier(production: ProductionSystem, economy: EconomySystem) -> void:
	match carrier_phase:
		CarrierPhase.IDLE:
			_try_load(production, economy)
		CarrierPhase.TO_STORE:
			carrier_minutes_left -= 1
			if carrier_minutes_left <= 0:
				for product_id in carrier_load:
					shelf[product_id] = shelf_count(product_id) + 1
				var delivered := carrier_load.duplicate()
				carrier_load.clear()
				carrier_phase = CarrierPhase.BACK
				carrier_minutes_left = _half_trip()
				carrier_delivered.emit(delivered)
				shelf_changed.emit()
		CarrierPhase.BACK:
			carrier_minutes_left -= 1
			if carrier_minutes_left <= 0:
				carrier_phase = CarrierPhase.IDLE
				carrier_returned.emit()


## Rafta yer ve fazla stok varsa en az bulunan ürünlerden başlayarak yükler.
func _try_load(production: ProductionSystem, economy: EconomySystem) -> void:
	var space := mini(_config.retail_items_per_trip, shelf_space())
	if space <= 0:
		return
	var candidates: Array[StringName] = []
	for product_id in IdSort.sorted(_data.products.keys()):
		if spare_stock(production, economy, product_id) > 0:
			candidates.append(product_id)
	if candidates.is_empty():
		return
	# Rafta en az olan önce: mağazada çeşit olsun.
	candidates.sort_custom(
		func(a: StringName, b: StringName) -> bool: return shelf_count(a) < shelf_count(b)
	)
	var load: Array[StringName] = []
	var index := 0
	while load.size() < space and not candidates.is_empty():
		var product_id := candidates[index % candidates.size()]
		if (
			spare_stock(production, economy, product_id) > 0
			and production.take_finished(product_id, 1) == 1
		):
			load.append(product_id)
			index += 1
		else:
			candidates.erase(product_id)
	if load.is_empty():
		return
	carrier_load = load
	carrier_phase = CarrierPhase.TO_STORE
	carrier_minutes_left = _half_trip()
	carrier_departed.emit(load.duplicate())


func _half_trip() -> int:
	return maxi(1, _config.retail_trip_minutes / 2)


func _serve_customer(economy: EconomySystem, stage: int) -> void:
	var wanted := wanted_products(stage)
	if wanted.is_empty():
		return
	var product_id := _pick(wanted)
	if shelf_count(product_id) > 0:
		shelf[product_id] -= 1
		var price := _data.products[product_id].sale_price
		sold_today[product_id] = sold_today.get(product_id, 0) + 1
		income_today += price
		economy.record_retail_sale(price)
		customer_served.emit(product_id, price)
		shelf_changed.emit()
	else:
		missed_today[product_id] = missed_today.get(product_id, 0) + 1
		customer_missed.emit(product_id)


func _pick(weights: Dictionary[StringName, int]) -> StringName:
	var total := 0
	for product_id in weights:
		total += weights[product_id]
	var roll := rng.randi_range(1, total)
	for product_id in weights:
		roll -= weights[product_id]
		if roll <= 0:
			return product_id
	return weights.keys()[0]
