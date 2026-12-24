class_name WorkerSystem
extends RefCounted
## İşçiler ve istasyon atamaları. Her istasyonda en fazla bir işçi çalışır.
## Gerçek (gizli) değerlerden üretim hızı ve hata olasılığı burada hesaplanır.

signal assignment_changed(worker_id: StringName, station_id: StringName, previous: StringName)

## Hız 0 → bu çarpan, hız 100 → MIN + RANGE. Öneri: 50 hız = 1.0 (reçete süresi).
const SPEED_MULTIPLIER_MIN := 0.5
const SPEED_MULTIPLIER_RANGE := 1.0

const TRAIT_FIXES_OTHERS := "fixes_others_defects"

var workers: Dictionary[StringName, WorkerState] = {}
var _config: GameConfig
var _valid_stations: Array[StringName] = []
var _order: Array[StringName] = []


func _init(data: GameData, station_ids: Array[StringName]) -> void:
	_config = data.config
	for definition in data.worker_list():
		workers[definition.id] = WorkerState.new(definition)
		_order.append(definition.id)
	_valid_stations = station_ids.duplicate()


## Sıralı işçi listesi (arayüz ve bekleme hücreleri için sabit sıra).
func worker_list() -> Array[WorkerState]:
	var result: Array[WorkerState] = []
	for worker_id in _order:
		result.append(workers[worker_id])
	return result


## İşçiyi istasyona atar. İstasyonda başka biri varsa o boşa çıkar.
func assign(worker_id: StringName, station_id: StringName) -> bool:
	if not workers.has(worker_id) or station_id not in _valid_stations:
		return false
	var worker := workers[worker_id]
	if worker.station_id == station_id:
		return true
	var occupant := worker_at(station_id)
	if occupant != null:
		_set_station(occupant, &"")
	_set_station(worker, station_id)
	return true


func unassign(worker_id: StringName) -> void:
	if workers.has(worker_id) and workers[worker_id].is_assigned():
		_set_station(workers[worker_id], &"")


func worker_at(station_id: StringName) -> WorkerState:
	for worker in workers.values():
		if worker.station_id == station_id:
			return worker
	return null


## İstasyondaki işçinin dakikada çıkardığı iş (reçete süresine göre). İşçi yoksa 0.
func station_rate(station_id: StringName) -> float:
	var worker := worker_at(station_id)
	if worker == null:
		return 0.0
	return speed_multiplier(worker)


func speed_multiplier(worker: WorkerState) -> float:
	var speed := worker.definition.stat(&"speed") / 100.0
	return SPEED_MULTIPLIER_MIN + SPEED_MULTIPLIER_RANGE * speed


## İstasyondaki işçinin bir adımda hata yapma olasılığı. İşçi yoksa 0.
func defect_chance(station_id: StringName) -> float:
	var worker := worker_at(station_id)
	if worker == null:
		return 0.0
	var attention := worker.definition.stat(&"attention") / 100.0
	return _config.defect_base_chance * (1.0 - attention)


## İstasyondaki işçinin, önceki istasyonlardan gelen bir hatayı düzeltme olasılığı.
func fix_chance(station_id: StringName) -> float:
	var worker := worker_at(station_id)
	if worker == null or TRAIT_FIXES_OTHERS not in worker.definition.traits:
		return 0.0
	return _config.defect_fix_chance


func _set_station(worker: WorkerState, station_id: StringName) -> void:
	var previous := worker.station_id
	worker.station_id = station_id
	assignment_changed.emit(worker.id(), station_id, previous)
