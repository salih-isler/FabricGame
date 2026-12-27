class_name WorkerSystem
extends RefCounted
## İşçiler ve istasyon atamaları. Her istasyonda kapasitesi (worker_slots) kadar işçi çalışır.
## Gerçek (gizli) değerlerden üretim hızı, hata olasılığı, yorgunluk ve mola burada hesaplanır.

signal assignment_changed(worker_id: StringName, station_id: StringName, previous: StringName)
signal break_started(worker_id: StringName)
signal break_ended(worker_id: StringName)
signal worker_added(worker_id: StringName)
signal worker_removed(worker_id: StringName)
## Yorgunluk ya da moral değişti (görüntü ifadeleri için).
signal condition_changed(worker_id: StringName)

## Hız 0 → bu çarpan, hız 100 → MIN + RANGE. Öneri: 50 hız = 1.0 (reçete süresi).
const SPEED_MULTIPLIER_MIN := 0.5
const SPEED_MULTIPLIER_RANGE := 1.0
## Dayanıklılık 0'da yorgunluk çarpanı; dayanıklılık 100'de bundan 1.0 düşülür.
const FATIGUE_STAMINA_BASE := 1.2
## Boşta (çalışmadan) geçen dakikada yorgunluğun azalma oranı (çalışırken artışın yarısı).
const IDLE_RECOVERY_RATIO := 0.5
const NEUTRAL_MORALE := 50.0

const TRAIT_FIXES_OTHERS := "fixes_others_defects"
const TRAIT_SLACKS := "slacks_when_unwatched"
const TRAIT_FAST_LEARNER := "fast_learner"
const TRAIT_TALKS_TO_RIVAL := "talks_to_rival"
const TRAINING_PERK := &"training"
## Öneri: izlenmeyen "gevşek" işçinin hız çarpanı.
const SLACK_SPEED := 0.8
## Öneri: hızlı öğrenenin her deneyim gününde hata çarpanındaki düşüş ve en fazla düşüş.
const LEARNING_PER_DAY := 0.05
const LEARNING_MAX := 0.5
## Günün deneyim sayılması için gereken en az çalışma dakikası.
const LEARNING_MIN_MINUTES := 60

var workers: Dictionary[StringName, WorkerState] = {}
## Gözetim var mı (gözlemci yönetici ya da kart basma saati): gevşek işçi yavaşlamaz.
var supervised := false
## Oyuncunun şu an seçili tuttuğu (izlediği) işçi.
var watched_worker: StringName = &""
## Verilirse güçlendirme/zayıflatma çarpanları uygulanır.
var effects: EffectSystem
var _config: GameConfig
var _data: GameData
## Tezgah → türü (kapasite ve hız türden gelir).
var _station_types: Dictionary[StringName, StringName] = {}
var _valid_stations: Array[StringName] = []
var _order: Array[StringName] = []


func _init(data: GameData, station_ids: Array[StringName]) -> void:
	_data = data
	_config = data.config
	for definition in data.worker_list():
		workers[definition.id] = WorkerState.new(definition)
		_order.append(definition.id)
	for station_id in station_ids:
		add_station(station_id)


## Sıralı işçi listesi (arayüz ve bekleme hücreleri için sabit sıra).
func worker_list() -> Array[WorkerState]:
	var result: Array[WorkerState] = []
	for worker_id in _order:
		result.append(workers[worker_id])
	return result


## İşçiyi istasyona atar. slot verilmezse ilk boş yere, boş yer yoksa ilk yere geçer.
## O yerde başka biri varsa boşa çıkar.
func assign(worker_id: StringName, station_id: StringName, slot: int = -1) -> bool:
	if not workers.has(worker_id) or station_id not in _valid_stations:
		return false
	if slot >= slot_count(station_id):
		return false
	var worker := workers[worker_id]
	if worker.station_id == station_id:
		return true
	if slot < 0:
		slot = maxi(0, _free_slot(station_id))
	var occupant := worker_in_slot(station_id, slot)
	if occupant != null:
		_set_station(occupant, &"")
	worker.slot = slot
	_set_station(worker, station_id)
	return true


## İstasyonda aynı anda çalışabilecek kişi sayısı.
func slot_count(station_id: StringName) -> int:
	var definition := _station_def(station_id)
	return definition.worker_slots if definition != null else 1


func worker_in_slot(station_id: StringName, slot: int) -> WorkerState:
	for worker in crew(station_id):
		if worker.slot == slot:
			return worker
	return null


## İstasyona atanmış işçiler, yerlerine göre sıralı.
func crew(station_id: StringName) -> Array[WorkerState]:
	var result: Array[WorkerState] = []
	if station_id == &"":
		return result
	for worker_id in _order:
		if workers[worker_id].station_id == station_id:
			result.append(workers[worker_id])
	result.sort_custom(func(a: WorkerState, b: WorkerState) -> bool: return a.slot < b.slot)
	return result


## Şu an başında olanlar: molada olan ya da ürün taşıyan sayılmaz.
func present_crew(station_id: StringName) -> Array[WorkerState]:
	return crew(station_id).filter(
		func(worker: WorkerState) -> bool: return not worker.is_on_break() and not worker.hauling
	)


## Kayıttan dönen işçilere tezgahlarında sırayla yer verir (kayıtta yer numarası tutulmaz).
func restore_slots() -> void:
	var used: Dictionary[StringName, int] = {}
	for worker in worker_list():
		if not worker.is_assigned():
			continue
		worker.slot = used.get(worker.station_id, 0)
		used[worker.station_id] = worker.slot + 1
		if worker.slot >= slot_count(worker.station_id):
			worker.station_id = &""
			worker.slot = 0


## İşe alınan yeni işçiyi ekler.
func add_worker(definition: WorkerDef, wage: int, perks: Array[StringName]) -> WorkerState:
	if workers.has(definition.id):
		return workers[definition.id]
	var worker := WorkerState.new(definition)
	worker.wage = wage
	worker.perks = perks.duplicate()
	worker.original = false
	workers[definition.id] = worker
	_order.append(definition.id)
	worker_added.emit(definition.id)
	return worker


## İşten çıkarır: istasyonu boşalır, listeden düşer.
func remove_worker(worker_id: StringName) -> void:
	if not workers.has(worker_id):
		return
	unassign(worker_id)
	workers.erase(worker_id)
	_order.erase(worker_id)
	worker_removed.emit(worker_id)


func payroll(perks: Dictionary) -> int:
	var total := 0
	for worker in workers.values():
		total += worker.wage
		for perk in worker.perks:
			if perks.has(perk):
				total += perks[perk].daily_cost
	return total


func original_count() -> int:
	var total := 0
	for worker in workers.values():
		if worker.original:
			total += 1
	return total


func average_morale() -> float:
	if workers.is_empty():
		return 0.0
	var total := 0.0
	for worker in workers.values():
		total += worker.morale
	return total / workers.size()


## Yeni kurulan makineye işçi atanabilsin.
func add_station(station_id: StringName, type_id: StringName = &"") -> void:
	if station_id not in _valid_stations:
		_valid_stations.append(station_id)
		_station_types[station_id] = type_id if type_id != &"" else station_id


func unassign(worker_id: StringName) -> void:
	if workers.has(worker_id) and workers[worker_id].is_assigned():
		_set_station(workers[worker_id], &"")


## İstasyonun ilk işçisi; kimse yoksa null.
func worker_at(station_id: StringName) -> WorkerState:
	var team := crew(station_id)
	return team[0] if not team.is_empty() else null


## İstasyondakilerin dakikada çıkardığı iş (reçete süresine göre): en hızlısı tam, diğerleri
## extra_worker_share kadar katkı verir. Başında kimse yoksa 0.
func station_rate(station_id: StringName) -> float:
	var rates: Array[float] = []
	for worker in present_crew(station_id):
		rates.append(_worker_rate(worker))
	if rates.is_empty():
		return 0.0
	rates.sort()
	var total: float = rates.pop_back()
	for rate in rates:
		total += rate * _config.extra_worker_share
	var definition := _station_def(station_id)
	return total * (definition.speed if definition != null else 1.0)


func _worker_rate(worker: WorkerState) -> float:
	var fatigue_factor := 1.0 - _config.fatigue_slowdown * worker.fatigue
	return (
		speed_multiplier(worker)
		* fatigue_factor
		* morale_speed_factor(worker)
		* _effect_speed(worker)
		* slack_factor(worker)
	)


## Yalnız hız değerinden gelen çarpan (yorgunluk, moral ve etkiler hariç).
func speed_multiplier(worker: WorkerState) -> float:
	var speed := worker.definition.stat(&"speed") / 100.0
	return SPEED_MULTIPLIER_MIN + SPEED_MULTIPLIER_RANGE * speed


func morale_speed_factor(worker: WorkerState) -> float:
	return 1.0 + _config.morale_speed_effect * (worker.morale - NEUTRAL_MORALE) / NEUTRAL_MORALE


func morale_defect_factor(worker: WorkerState) -> float:
	return 1.0 - _config.morale_defect_effect * (worker.morale - NEUTRAL_MORALE) / NEUTRAL_MORALE


## İstasyonda bir adımda hata yapılma olasılığı: başındakilerin ortalaması. İşçi yoksa 0.
func defect_chance(station_id: StringName) -> float:
	var team := _responsible_crew(station_id)
	if team.is_empty():
		return 0.0
	var total := 0.0
	for worker in team:
		total += _worker_defect_chance(worker)
	return total / team.size()


## Hatayı yapan kişi: birden çok kişi varsa dikkatsiz olanın çıkma payı daha yüksektir.
func defect_maker(station_id: StringName, rng: RandomNumberGenerator) -> StringName:
	var team := _responsible_crew(station_id)
	if team.is_empty():
		return &""
	if team.size() == 1:
		return team[0].id()
	var roll := rng.randf() * defect_chance(station_id) * team.size()
	for worker in team:
		roll -= _worker_defect_chance(worker)
		if roll < 0.0:
			return worker.id()
	return team[-1].id()


func _responsible_crew(station_id: StringName) -> Array[WorkerState]:
	var present := present_crew(station_id)
	return present if not present.is_empty() else crew(station_id)


func _worker_defect_chance(worker: WorkerState) -> float:
	var attention := worker.definition.stat(&"attention") / 100.0
	var chance := _config.defect_base_chance * (1.0 - attention) * morale_defect_factor(worker)
	if effects != null:
		chance *= effects.defect_factor(worker.id())
	chance *= learning_factor(worker)
	return clampf(chance, 0.0, 1.0)


## İstasyondakilerden birinin, önceki istasyonlardan gelen bir hatayı düzeltme olasılığı.
func fix_chance(station_id: StringName) -> float:
	for worker in crew(station_id):
		if TRAIT_FIXES_OTHERS in worker.definition.traits:
			return _config.defect_fix_chance
	return 0.0


## Bir iş dakikası: çalışanlar yorulur, yorgunluk eşiğini geçen molaya çıkar,
## moladakilerin süresi azalır, boştakiler dinlenir.
func tick_minute(production: ProductionSystem) -> void:
	for worker_id in _order:
		var worker := workers[worker_id]
		if worker.is_on_break():
			worker.break_left -= 1
			if worker.break_left == 0:
				worker.fatigue = maxf(0.0, worker.fatigue - _config.break_recovery)
				break_ended.emit(worker_id)
				condition_changed.emit(worker_id)
			continue
		var at_machine := (
			worker.is_assigned()
			and production.stations.has(worker.station_id)
			and production.stations[worker.station_id].is_busy()
		)
		var working := worker.hauling or at_machine
		var before := worker.fatigue
		if working:
			worker.worked_today += 1
			worker.fatigue = minf(1.0, worker.fatigue + fatigue_gain(worker))
			# Elinde ürün varken mola verilmez; önce taşımayı bitirir.
			var tired := worker.fatigue >= _config.break_threshold
			if tired and not worker.hauling and _config.break_minutes > 0:
				worker.break_left = _config.break_minutes
				break_started.emit(worker_id)
		else:
			var recovery := _config.fatigue_per_minute * IDLE_RECOVERY_RATIO
			worker.fatigue = maxf(0.0, worker.fatigue - recovery)
		if _crossed_tenth(before, worker.fatigue):
			condition_changed.emit(worker_id)


## Çalışılan bir dakikada eklenen yorgunluk.
func fatigue_gain(worker: WorkerState) -> float:
	var stamina := worker.definition.stat(&"stamina") / 100.0
	var gain := _config.fatigue_per_minute * (FATIGUE_STAMINA_BASE - stamina)
	if effects != null:
		gain *= effects.fatigue_factor(worker.id())
	return gain


## Gün sonu: aşırı yorgunluk morali düşürür, etkilerin günlük moral değişimi uygulanır.
func end_day() -> void:
	for worker_id in _order:
		var worker := workers[worker_id]
		if worker.fatigue >= _config.break_threshold:
			worker.change_morale(-_config.morale_overwork_penalty)
		if effects != null:
			worker.change_morale(effects.morale_change(worker_id))
		if _is_learner(worker) and worker.worked_today >= LEARNING_MIN_MINUTES:
			worker.experience_days += 2 if TRAINING_PERK in worker.perks else 1
		condition_changed.emit(worker_id)


## Yeni sabah: yorgunluk ve molalar sıfırlanır, moral olağan değerine biraz yaklaşır.
func start_day() -> void:
	for worker_id in _order:
		var worker := workers[worker_id]
		worker.fatigue = 0.0
		worker.break_left = 0
		worker.worked_today = 0
		var base := float(worker.definition.stat(&"morale"))
		worker.morale = lerpf(worker.morale, base, _config.morale_daily_drift)
		condition_changed.emit(worker_id)


## Bütün işçilerin moralini değiştirir (olay sonuçları için).
func change_morale_all(amount: float) -> void:
	for worker_id in _order:
		workers[worker_id].change_morale(amount)
		condition_changed.emit(worker_id)


## "Sen yokken yavaşlar": gözetim yoksa ve oyuncu onu izlemiyorsa yavaşlar.
func slack_factor(worker: WorkerState) -> float:
	if TRAIT_SLACKS not in worker.definition.traits:
		return 1.0
	if supervised or watched_worker == worker.id():
		return 1.0
	return SLACK_SPEED


## "İyi eğitilirse en iyisi olur": çalıştıkça hatası azalır (eğitim yan hakkıyla iki kat hızlı).
func learning_factor(worker: WorkerState) -> float:
	if not _is_learner(worker):
		return 1.0
	return 1.0 - minf(LEARNING_MAX, LEARNING_PER_DAY * worker.experience_days)


func _is_learner(worker: WorkerState) -> bool:
	return TRAIT_FAST_LEARNER in worker.definition.traits


func _effect_speed(worker: WorkerState) -> float:
	return effects.speed_factor(worker.id()) if effects != null else 1.0


## İlk boş yer; yoksa -1.
func _free_slot(station_id: StringName) -> int:
	for slot in slot_count(station_id):
		if worker_in_slot(station_id, slot) == null:
			return slot
	return -1


func _station_def(station_id: StringName) -> StationDef:
	return _data.stations.get(_station_types.get(station_id, station_id))


func _set_station(worker: WorkerState, station_id: StringName) -> void:
	var previous := worker.station_id
	if station_id == &"":
		worker.slot = 0
	worker.station_id = station_id
	assignment_changed.emit(worker.id(), station_id, previous)


static func _crossed_tenth(before: float, after: float) -> bool:
	return floori(before * 10.0) != floori(after * 10.0)
