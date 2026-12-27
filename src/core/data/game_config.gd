class_name GameConfig
extends RefCounted
## Genel oyun ayarları (data/config/game.json).

var work_start: int
var work_end: int
var seconds_per_game_minute: float
var workshop_size: Vector2i
## Dikkati 0 olan işçinin bir adımda hata yapma olasılığı. Dikkat arttıkça doğrusal azalır.
var defect_base_chance: float
## "fixes_others_defects" özellikli işçinin gelen bir hatayı düzeltme olasılığı.
var defect_fix_chance: float
## Yorgunluk: çalışılan her dakika eklenen temel miktar (dayanıklılık 0 için 1.2 katı,
## dayanıklılık 100 için 0.2 katı uygulanır).
var fatigue_per_minute: float
## Tam yorgunlukta hızdan düşülen oran.
var fatigue_slowdown: float
## Bu yorgunluğa ulaşan işçi mola verir.
var break_threshold: float
var break_minutes: int
## Mola sonunda yorgunluktan düşülen miktar.
var break_recovery: float
## Moral 100'de hız çarpanına eklenen, moral 0'da düşülen oran (50 = etkisiz).
var morale_speed_effect: float
## Moral 0'da hata olasılığına eklenen, moral 100'de düşülen oran.
var morale_defect_effect: float
## Her gece moralin işçinin olağan moraline doğru yaklaşma oranı.
var morale_daily_drift: float
## Günü aşırı yorgun bitiren işçinin moral kaybı.
var morale_overwork_penalty: int
## Tahmini değerler (görev 2.1): ilk aralık genişliği, gözlemle inilebilecek en dar genişlik.
var knowledge_initial_width: int
var knowledge_min_width: int
## Bu kadar gözlem dakikasında bir aralık daralır.
var knowledge_observe_minutes: int
## Her daralmada genişlikten düşülen oran.
var knowledge_shrink: float
## Dayanıklılık yalnız bu saatten sonra gözlenebilir (öğleden sonra yorulma).
var knowledge_afternoon_start: int
## Gizli değer kaç gözlem dakikasında açılır. 0 = baştan bilinir, -1 = gözlemle açılmaz.
var knowledge_reveal_minutes: Dictionary[StringName, int] = {}
## Ürün taşıyan çalışan dakikada kaç hücre yürür (0 = ürünler kendiliğinden geçer).
var transport_cells_per_minute := 0.0
## Aynı tezgahta en hızlı çalışandan sonrakilerin hıza katkı oranı.
var extra_worker_share := 0.7
## Makinenin çıkışında bekleyebilecek ürün; dolunca makine durur.
var transport_output_limit := 1
## Depoda tutulabilecek sağlam ürün (eklentiler artırır).
var storage_base: int
## Gün sonunda teslim edilebilecek en fazla ürün (araçlar artırır).
var delivery_base: int
## Büyüme aşamaları, aşama numarasına göre sıralı.
var stages: Array[StageDef] = []
## Sipariş üretimi: bu günden itibaren her sabah müşterilerden teklif üretilir.
var orders_from_day: int
var orders_base: int
var orders_per_stage: int
## İtibar 50'den her bu kadar sapmada günlük teklif sayısı bir artar/azalır.
var orders_reputation_step: int
## Hikaye kartları açık mı. Kapalıyken hiç kart gelmez; oyun yalnız iflasla biter.
var story_enabled := true
## 28. günün son kartları ("final" grubu) gelsin mi. Kapalıyken oyun o gün bitmez.
var story_finals_enabled := true
## Perakende mağazası: günlük müşteri (itibar 50'de), itibarın her retail_reputation_step
## puanında ±1 müşteri, raf kapasitesi, taşıyıcı ve ürün başına müşteri ilgisi (ağırlık).
var retail_customers_per_day := 0
## Mağaza yeni açıldı: ilk gün bu kadar müşteri, her retail_growth_every_days günde bir kişi artar.
var retail_customers_start := 0
var retail_growth_every_days := 1
## Fabrikanın ilk aşamadan sonraki her aşaması günlük müşteriye bu kadar ekler.
var retail_customers_per_stage := 0
var retail_reputation_step := 10
var retail_shelf_capacity := 0
var retail_carrier_name := ""
var retail_carrier_wage := 0
var retail_items_per_trip := 1
var retail_trip_minutes := 20
var retail_demand: Dictionary[StringName, int] = {}
## Sonradan işe alınabilen satış görevlisi: tezgahta durur, müşteriyi oranca artırır.
var retail_salesperson_name := ""
var retail_salesperson_wage := 0
var retail_salesperson_bonus := 0.0
var retail_salesperson_unlock_day := 1
## Banka: çekilebilecek kredi tutarları, faiz (toplam, oran), vade (gün; her gün eşit taksit),
## otomatik acil kredinin faizi ve aşamaya göre en fazla toplam borç.
var bank_loan_options: Array[int] = []
var bank_interest := 0.0
var bank_term_days := 10
var bank_emergency_interest := 0.0
var bank_limit_by_stage: Array[int] = []
## Oyun başındaki kasa (₺).
var starting_money: int
## Malzeme alırken kasanın inebileceği en düşük değer: -credit_limit (₺).
var credit_limit: int
## Borç taksitleri: gün → tutar. Günün sonunda ödenemezse oyun biter.
var debt_installments: Dictionary[int, int] = {}


static func from_dict(data: Dictionary, reader: DataReader) -> GameConfig:
	var config := GameConfig.new()
	config.work_start = reader.read_clock(data, "work_start")
	config.work_end = reader.read_clock(data, "work_end")
	config.seconds_per_game_minute = reader.read_float(data, "seconds_per_game_minute", 0.01, 10.0)
	config.workshop_size = reader.read_vector2i(data, "workshop_size", 4, 64)
	config.defect_base_chance = reader.read_float(data, "defect_base_chance", 0.0, 1.0)
	config.defect_fix_chance = reader.read_float(data, "defect_fix_chance", 0.0, 1.0)
	var fatigue := reader.read_dict(data, "fatigue")
	config.fatigue_per_minute = reader.read_float(fatigue, "per_minute", 0.0, 1.0)
	config.fatigue_slowdown = reader.read_float(fatigue, "slowdown", 0.0, 1.0)
	config.break_threshold = reader.read_float(fatigue, "break_threshold", 0.0, 1.0)
	config.break_minutes = reader.read_int(fatigue, "break_minutes", 0, 600)
	config.break_recovery = reader.read_float(fatigue, "break_recovery", 0.0, 1.0)
	var morale := reader.read_dict(data, "morale")
	config.morale_speed_effect = reader.read_float(morale, "speed_effect", 0.0, 1.0)
	config.morale_defect_effect = reader.read_float(morale, "defect_effect", 0.0, 1.0)
	config.morale_daily_drift = reader.read_float(morale, "daily_drift", 0.0, 1.0)
	config.morale_overwork_penalty = reader.read_int(morale, "overwork_penalty", 0, 100)
	var knowledge := reader.read_dict(data, "knowledge")
	config.knowledge_initial_width = reader.read_int(knowledge, "initial_width", 1, 100)
	config.knowledge_min_width = reader.read_int(knowledge, "min_width", 0, 100)
	config.knowledge_observe_minutes = reader.read_int(knowledge, "observe_minutes", 1, 10000)
	config.knowledge_shrink = reader.read_float(knowledge, "shrink", 0.0, 1.0)
	config.knowledge_afternoon_start = reader.read_clock(knowledge, "afternoon_start")
	var reveal := reader.read_dict(knowledge, "reveal_minutes")
	for stat in WorkerDef.STAT_KEYS:
		config.knowledge_reveal_minutes[stat] = reader.read_int(reveal, stat, -1, 100000)
	config.storage_base = reader.read_int(data, "storage_base", 1, 100000)
	config.delivery_base = reader.read_int(data, "delivery_base", 1, 100000)
	for raw_stage in reader.read_array(data, "stages", true):
		if raw_stage is Dictionary:
			config.stages.append(StageDef.from_dict(raw_stage, reader))
	config.stages.sort_custom(func(a: StageDef, b: StageDef) -> bool: return a.stage < b.stage)
	var generation := reader.read_dict(data, "order_generation")
	config.orders_from_day = reader.read_int(generation, "from_day", 1, 1000)
	config.orders_base = reader.read_int(generation, "base_offers", 0, 20)
	config.orders_per_stage = reader.read_int(generation, "per_stage", 0, 20)
	config.orders_reputation_step = reader.read_int(generation, "reputation_step", 1, 100)
	if data.has("extra_worker_share"):
		config.extra_worker_share = reader.read_float(data, "extra_worker_share", 0.0, 1.0)
	if data.has("transport"):
		var transport := reader.read_dict(data, "transport")
		config.transport_cells_per_minute = reader.read_float(
			transport, "cells_per_minute", 0.0, 100.0
		)
		config.transport_output_limit = reader.read_int(transport, "output_limit", 1, 100)
	if data.has("bank"):
		_read_bank(config, reader.read_dict(data, "bank"), reader)
	if data.has("retail"):
		_read_retail(config, reader.read_dict(data, "retail"), reader)
	for key: String in ["story_enabled", "story_finals_enabled"]:
		if data.has(key):
			if data[key] is bool:
				config.set(key, data[key])
			else:
				reader.add_error("'%s' true ya da false olmalı" % key)
	config.starting_money = reader.read_int(data, "starting_money", 0, 100000000)
	config.credit_limit = reader.read_int(data, "credit_limit", 0, 100000000)
	for raw in reader.read_array(data, "debt_installments", true):
		if not raw is Dictionary:
			reader.add_error("'debt_installments' içindeki her öğe nesne olmalı")
			continue
		var day := reader.read_int(raw, "day", 1, 1000)
		config.debt_installments[day] = reader.read_int(raw, "amount", 0, 100000000)
	if config.work_start >= config.work_end:
		reader.add_error("'work_start' 'work_end'den önce olmalı")
	return config


static func _read_retail(config: GameConfig, retail: Dictionary, reader: DataReader) -> void:
	config.retail_customers_per_day = reader.read_int(retail, "customers_per_day", 0, 1000)
	config.retail_customers_start = config.retail_customers_per_day
	if retail.has("customers_start"):
		config.retail_customers_start = reader.read_int(retail, "customers_start", 0, 1000)
	if retail.has("growth_every_days"):
		config.retail_growth_every_days = reader.read_int(retail, "growth_every_days", 1, 365)
	if retail.has("customers_per_stage"):
		config.retail_customers_per_stage = reader.read_int(retail, "customers_per_stage", 0, 1000)
	config.retail_reputation_step = reader.read_int(retail, "reputation_step", 1, 100)
	config.retail_shelf_capacity = reader.read_int(retail, "shelf_capacity", 0, 10000)
	var carrier := reader.read_dict(retail, "carrier")
	config.retail_carrier_name = reader.read_string(carrier, "name")
	config.retail_carrier_wage = reader.read_int(carrier, "wage", 0, 100000)
	config.retail_items_per_trip = reader.read_int(carrier, "items_per_trip", 1, 100)
	config.retail_trip_minutes = reader.read_int(carrier, "trip_minutes", 2, 600)
	if retail.has("salesperson"):
		var seller := reader.read_dict(retail, "salesperson")
		config.retail_salesperson_name = reader.read_string(seller, "name")
		config.retail_salesperson_wage = reader.read_int(seller, "wage", 0, 100000)
		config.retail_salesperson_bonus = reader.read_float(seller, "customer_bonus", 0.0, 5.0)
		config.retail_salesperson_unlock_day = reader.read_int(seller, "unlock_day", 1, 1000)
	var demand := reader.read_dict(retail, "demand")
	for product_id in demand:
		config.retail_demand[StringName(product_id)] = reader.read_int(demand, product_id, 0, 1000)


static func _read_bank(config: GameConfig, bank: Dictionary, reader: DataReader) -> void:
	for value in reader.read_array(bank, "loan_options"):
		config.bank_loan_options.append(int(value))
	config.bank_interest = reader.read_float(bank, "interest", 0.0, 5.0)
	config.bank_term_days = reader.read_int(bank, "term_days", 1, 365)
	config.bank_emergency_interest = reader.read_float(bank, "emergency_interest", 0.0, 5.0)
	for value in reader.read_array(bank, "limit_by_stage"):
		config.bank_limit_by_stage.append(int(value))
