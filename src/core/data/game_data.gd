class_name GameData
extends RefCounted
## data/ klasöründeki bütün tanımlar. Yüklerken her dosyayı doğrular, dosyalar arası
## başvuruları (ürün adımındaki istasyon gibi) kontrol eder ve hataları toplar.

const DEFAULT_ROOT := "res://data"
const CONFIG_PATH := "config/game.json"
const LAYOUT_PATH := "config/workshop_layout.json"
const INTRO_PATH := "config/intro.json"
const WORKERS_DIR := "workers"
const STATIONS_DIR := "stations"
const PRODUCTS_DIR := "products"
const ORDERS_DIR := "orders"
const UPGRADES_DIR := "upgrades"
const EVENTS_DIR := "events"
const ENDINGS_DIR := "endings"
const PERKS_DIR := "perks"
const MANAGER_CLASSES_DIR := "manager_classes"
const CANDIDATES_DIR := "candidates"
const MARKETS_DIR := "markets"
const CUSTOMERS_DIR := "customers"

static var _default: GameData

var config: GameConfig
var layout: WorkshopLayout
var workers: Dictionary[StringName, WorkerDef] = {}
var stations: Dictionary[StringName, StationDef] = {}
var products: Dictionary[StringName, ProductDef] = {}
var orders: Dictionary[StringName, OrderDef] = {}
var upgrades: Dictionary[StringName, UpgradeDef] = {}
var events: Dictionary[StringName, EventDef] = {}
var endings: Dictionary[StringName, EndingDef] = {}
var perks: Dictionary[StringName, PerkDef] = {}
var manager_classes: Dictionary[StringName, ManagerClassDef] = {}
var candidates: Dictionary[StringName, CandidateDef] = {}
var markets: Dictionary[StringName, MarketDef] = {}
var customers: Dictionary[StringName, CustomerDef] = {}
## Yeni oyunun başındaki mektup (isteğe bağlı dosya): selam, sayfalar ve imza.
var intro_greeting := ""
var intro_pages: Array[String] = []
var intro_signature := ""
var errors: Array[String] = []


## Varsayılan veri klasörünü bir kez yükler ve önbellekte tutar.
static func load_default() -> GameData:
	if _default == null:
		_default = load_from(DEFAULT_ROOT)
		for message in _default.errors:
			push_error("Veri hatası: " + message)
	return _default


static func load_from(root: String) -> GameData:
	var data := GameData.new()
	data._load_config(root.path_join(CONFIG_PATH))
	data._load_layout(root.path_join(LAYOUT_PATH))
	data._load_intro(root.path_join(INTRO_PATH))
	for raw in data._read_folder(root.path_join(WORKERS_DIR)):
		data._add(data.workers, WorkerDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(STATIONS_DIR)):
		data._add(data.stations, StationDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(PRODUCTS_DIR)):
		data._add(data.products, ProductDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(ORDERS_DIR), true):
		data._add(data.orders, OrderDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(UPGRADES_DIR), true):
		data._add(data.upgrades, UpgradeDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(EVENTS_DIR), true):
		data._add(data.events, EventDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(ENDINGS_DIR), true):
		data._add(data.endings, EndingDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(PERKS_DIR), true):
		data._add(data.perks, PerkDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(MANAGER_CLASSES_DIR), true):
		data._add(data.manager_classes, ManagerClassDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(CANDIDATES_DIR), true):
		data._add(data.candidates, CandidateDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(MARKETS_DIR), true):
		data._add(data.markets, MarketDef.from_dict(raw.data, raw.reader), raw)
	for raw in data._read_folder(root.path_join(CUSTOMERS_DIR), true):
		data._add(data.customers, CustomerDef.from_dict(raw.data, raw.reader), raw)
	data._check_references()
	return data


func is_valid() -> bool:
	return errors.is_empty()


## Oyunda ilk siparişin gelebileceği gün.
func first_order_day() -> int:
	var first := config.orders_from_day
	for order_id in orders:
		first = mini(first, orders[order_id].offer_day)
	return first


## Belirli bir günde teklif edilen siparişler, kimliğe göre sıralı.
func orders_offered_on(day: int) -> Array[OrderDef]:
	var result: Array[OrderDef] = []
	for order_id in IdSort.sorted(orders.keys()):
		if orders[order_id].offer_day == day:
			result.append(orders[order_id])
	return result


## Belirli gün ve anda tetiklenebilecek olaylar, kimliğe göre sıralı (koşullar ayrıca bakılır).
func events_at(day: int, when: StringName) -> Array[EventDef]:
	var result: Array[EventDef] = []
	for event_id in IdSort.sorted(events.keys()):
		var event := events[event_id]
		if event.day == day and event.when == when:
			result.append(event)
	return result


func upgrade_list() -> Array[UpgradeDef]:
	var result: Array[UpgradeDef] = []
	for upgrade_id in IdSort.sorted(upgrades.keys()):
		result.append(upgrades[upgrade_id])
	return result


func market_list() -> Array[MarketDef]:
	var result: Array[MarketDef] = []
	for market_id in IdSort.sorted(markets.keys()):
		result.append(markets[market_id])
	return result


func customer_list() -> Array[CustomerDef]:
	var result: Array[CustomerDef] = []
	for customer_id in IdSort.sorted(customers.keys()):
		result.append(customers[customer_id])
	return result


func candidate_list() -> Array[CandidateDef]:
	var result: Array[CandidateDef] = []
	for candidate_id in IdSort.sorted(candidates.keys()):
		result.append(candidates[candidate_id])
	return result


func worker_list() -> Array[WorkerDef]:
	var result: Array[WorkerDef] = []
	for worker_id in IdSort.sorted(workers.keys()):
		result.append(workers[worker_id])
	return result


func _load_config(path: String) -> void:
	var reader := DataReader.new(path)
	var raw: Variant = _read_json(path, reader)
	config = GameConfig.from_dict(raw if raw is Dictionary else {}, reader)
	errors.append_array(reader.errors)


func _load_intro(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var reader := DataReader.new(path)
	var raw: Variant = _read_json(path, reader)
	var data: Dictionary = raw if raw is Dictionary else {}
	intro_greeting = reader.read_string(data, "greeting")
	intro_pages = reader.read_string_array(data, "pages", false)
	intro_signature = reader.read_string(data, "signature")
	errors.append_array(reader.errors)


func _load_layout(path: String) -> void:
	var reader := DataReader.new(path)
	var raw: Variant = _read_json(path, reader)
	layout = WorkshopLayout.from_dict(raw if raw is Dictionary else {}, reader)
	errors.append_array(reader.errors)


## Klasördeki her .json dosyasını okur: [{path, data, reader}, ...]
func _read_folder(dir_path: String, optional: bool = false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		if not optional:
			errors.append("%s: klasör bulunamadı" % dir_path)
		return result
	var files := dir.get_files()
	files.sort()
	for file_name in files:
		if file_name.get_extension() != "json":
			continue
		var path := dir_path.path_join(file_name)
		var reader := DataReader.new(path)
		var raw: Variant = _read_json(path, reader)
		if raw is Dictionary:
			result.append({"path": path, "data": raw, "reader": reader})
		else:
			if not reader.has_errors():
				reader.add_error("kök öğe nesne olmalı")
			errors.append_array(reader.errors)
	return result


func _read_json(path: String, reader: DataReader) -> Variant:
	if not FileAccess.file_exists(path):
		reader.add_error("dosya bulunamadı")
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		reader.add_error("satır %d: %s" % [json.get_error_line(), json.get_error_message()])
		return null
	return json.data


func _add(target: Dictionary, item: Variant, raw: Dictionary) -> void:
	var reader: DataReader = raw.reader
	var expected_id := StringName((raw.path as String).get_file().get_basename())
	if item.id != expected_id:
		reader.add_error("'id' (%s) dosya adıyla (%s) aynı olmalı" % [item.id, expected_id])
	if target.has(item.id):
		reader.add_error("'%s' kimliği tekrar kullanılmış" % item.id)
	errors.append_array(reader.errors)
	if not reader.has_errors():
		target[item.id] = item


func _check_references() -> void:
	var grid_rect := Rect2i(Vector2i.ZERO, config.workshop_size)
	for station_id in layout.station_cells:
		var cell := layout.station_cells[station_id]
		if not stations.has(station_id):
			errors.append("workshop_layout: bilinmeyen istasyon '%s'" % station_id)
		if not grid_rect.has_point(cell):
			errors.append("workshop_layout: '%s' atölye dışında %s" % [station_id, cell])
	if not grid_rect.has_point(layout.output_cell):
		errors.append("workshop_layout: 'output_cell' atölye dışında %s" % layout.output_cell)
	if not grid_rect.has_point(layout.reject_cell):
		errors.append("workshop_layout: 'reject_cell' atölye dışında %s" % layout.reject_cell)
	for cell in layout.idle_cells:
		if not grid_rect.has_point(cell):
			errors.append("workshop_layout: bekleme hücresi atölye dışında %s" % cell)
	if layout.idle_cells.size() < workers.size():
		errors.append("workshop_layout: bekleme hücresi işçi sayısından az")
	for event: EventDef in events.values():
		for choice in event.choices:
			for effect in choice.effects:
				_check_story_effect("events/%s" % event.id, effect)
	for ending_id in [&"bankrupt"]:
		if not endings.is_empty() and not endings.has(ending_id):
			errors.append("endings: '%s' sonu eksik" % ending_id)
	for product_id in config.retail_demand:
		if not products.is_empty() and not products.has(product_id):
			errors.append(
				"config/game.json: retail.demand içinde bilinmeyen ürün '%s'" % product_id
			)
	for customer: CustomerDef in customers.values():
		for product in customer.products:
			if not products.has(product):
				errors.append("customers/%s: bilinmeyen ürün '%s'" % [customer.id, product])
		if customer.is_export() and not markets.has(customer.market_id):
			errors.append("customers/%s: bilinmeyen pazar '%s'" % [customer.id, customer.market_id])
	for candidate: CandidateDef in candidates.values():
		var context := "candidates/%s" % candidate.id
		if candidate.role != CandidateDef.ROLE_WORKER and not manager_classes.has(candidate.role):
			errors.append("%s: bilinmeyen rol '%s'" % [context, candidate.role])
		if workers.has(candidate.id):
			errors.append("%s: işçi kimliğiyle çakışıyor" % context)
		for perk in candidate.perks:
			if not perks.has(perk):
				errors.append("%s: bilinmeyen yan hak '%s'" % [context, perk])
	for order: OrderDef in orders.values():
		if not products.has(order.product_id):
			errors.append("orders/%s: bilinmeyen ürün '%s'" % [order.id, order.product_id])
	for product: ProductDef in products.values():
		for step in product.steps:
			if not stations.has(step.station_id):
				errors.append(
					"products/%s: bilinmeyen istasyon '%s'" % [product.id, step.station_id]
				)


func _check_story_effect(context: String, effect: StoryEffectDef) -> void:
	match effect.type:
		"morale":
			if effect.target != &"" and not workers.has(effect.target):
				errors.append("%s: bilinmeyen işçi '%s'" % [context, effect.target])
		"effect":
			var target := effect.timed_effect.target
			if target != &"" and not workers.has(target):
				errors.append("%s: bilinmeyen işçi '%s'" % [context, target])
		"accept_order":
			if not orders.has(effect.order_id):
				errors.append("%s: bilinmeyen sipariş '%s'" % [context, effect.order_id])
		"station_downtime":
			if not stations.has(effect.station_id):
				errors.append("%s: bilinmeyen istasyon '%s'" % [context, effect.station_id])
		"reveal":
			if not workers.has(effect.worker_id):
				errors.append("%s: bilinmeyen işçi '%s'" % [context, effect.worker_id])
			if effect.stat not in WorkerDef.STAT_KEYS:
				errors.append("%s: bilinmeyen değer '%s'" % [context, effect.stat])
		"end_game":
			if not endings.has(effect.ending_id):
				errors.append("%s: bilinmeyen son '%s'" % [context, effect.ending_id])
