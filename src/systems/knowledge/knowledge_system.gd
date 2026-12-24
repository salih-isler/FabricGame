class_name KnowledgeSystem
extends RefCounted
## Tahmini değerler (görev 2.1). Oyuncu gerçek sayıları görmez; her işçi ve her değer için bir
## aralık ya da "?" görür. İşçiyi çalışırken izlemek aralığı daraltır ve gizli değerleri açar;
## eklentiler (görev 2.3) gözlemi hızlandırır ya da değerleri doğrudan açar.

signal estimate_changed(worker_id: StringName, stat: StringName)

const STAT_MIN := 0
const STAT_MAX := 100

## estimates[worker_id][stat] = StatEstimate
var estimates: Dictionary[StringName, Dictionary] = {}
var observation_multiplier := 1.0
var rng := RandomNumberGenerator.new()
var _config: GameConfig
var _workers: WorkerSystem


func _init(data: GameData, workers: WorkerSystem, seed_value: int) -> void:
	_config = data.config
	_workers = workers
	rng.seed = seed_value
	for worker in workers.worker_list():
		var per_stat := {}
		for stat in WorkerDef.STAT_KEYS:
			var estimate := StatEstimate.new()
			estimate.next_shrink_at = _config.knowledge_observe_minutes
			per_stat[stat] = estimate
		estimates[worker.id()] = per_stat
	for worker in workers.worker_list():
		for stat in WorkerDef.STAT_KEYS:
			if _config.knowledge_reveal_minutes.get(stat, -1) == 0:
				_reveal(worker, stat, _config.knowledge_initial_width)


## İşe alınan işçi için tahminler: baştan bilinenler açık, gerisi "?".
func add_worker(worker: WorkerState) -> void:
	if estimates.has(worker.id()):
		return
	var per_stat := {}
	for stat in WorkerDef.STAT_KEYS:
		var estimate := StatEstimate.new()
		estimate.next_shrink_at = _config.knowledge_observe_minutes
		per_stat[stat] = estimate
	estimates[worker.id()] = per_stat
	for stat in WorkerDef.STAT_KEYS:
		if _config.knowledge_reveal_minutes.get(stat, -1) == 0:
			_reveal(worker, stat, _config.knowledge_initial_width)


func estimate(worker_id: StringName, stat: StringName) -> StatEstimate:
	return estimates[worker_id][stat]


func text(worker_id: StringName, stat: StringName) -> String:
	return estimate(worker_id, stat).text()


## Bir iş dakikası gözlemi: çalışan (molada olmayan) her işçi hakkında bilgi birikir.
func observe_minute(production: ProductionSystem, minute_of_day: int) -> void:
	for worker in _workers.worker_list():
		if not _is_observable(worker, production):
			continue
		for stat in WorkerDef.STAT_KEYS:
			if stat == &"stamina" and minute_of_day < _config.knowledge_afternoon_start:
				continue
			_observe(worker, stat, observation_multiplier)


## Bir değeri hemen açar ya da verilen genişliğe kadar daraltır (eklentiler için).
func reveal(worker_id: StringName, stat: StringName, width: int) -> void:
	var worker := _workers.workers[worker_id]
	var current := estimate(worker_id, stat)
	if not current.known:
		_reveal(worker, stat, width)
	elif current.width() > width:
		_narrow_to(worker, stat, width)


func reveal_all(stat: StringName, width: int) -> void:
	for worker in _workers.worker_list():
		reveal(worker.id(), stat, width)


func _is_observable(worker: WorkerState, production: ProductionSystem) -> bool:
	if not worker.is_assigned() or worker.is_on_break():
		return false
	if not production.stations.has(worker.station_id):
		return false
	return production.stations[worker.station_id].is_busy()


func _observe(worker: WorkerState, stat: StringName, amount: float) -> void:
	var current := estimate(worker.id(), stat)
	var reveal_at: int = _config.knowledge_reveal_minutes.get(stat, -1)
	if reveal_at < 0 and not current.known:
		return
	current.observed += amount
	if not current.known:
		if current.observed >= reveal_at:
			_reveal(worker, stat, _config.knowledge_initial_width)
			current.next_shrink_at = current.observed + _config.knowledge_observe_minutes
		return
	while current.observed >= current.next_shrink_at:
		current.next_shrink_at += _config.knowledge_observe_minutes
		var target := roundi(current.width() * (1.0 - _config.knowledge_shrink))
		target = maxi(target, _config.knowledge_min_width)
		if target >= current.width():
			break
		_narrow_to(worker, stat, target)


## Gerçek değeri içeren, verilen genişlikte, rastgele konumlu bir aralık açar.
func _reveal(worker: WorkerState, stat: StringName, width: int) -> void:
	var current := estimate(worker.id(), stat)
	var truth := worker.definition.stat(stat)
	width = clampi(width, 0, STAT_MAX - STAT_MIN)
	var low := clampi(truth - rng.randi_range(0, width), STAT_MIN, STAT_MAX - width)
	current.known = true
	current.low = mini(low, truth)
	current.high = maxi(current.low + width, truth)
	estimate_changed.emit(worker.id(), stat)


## Aralığı, gerçek değeri içinde tutarak verilen genişliğe daraltır.
func _narrow_to(worker: WorkerState, stat: StringName, width: int) -> void:
	var current := estimate(worker.id(), stat)
	var truth := worker.definition.stat(stat)
	var min_low := maxi(current.low, truth - width)
	var max_low := mini(current.high - width, truth)
	if max_low < min_low:
		return
	current.low = rng.randi_range(min_low, max_low)
	current.high = current.low + width
	estimate_changed.emit(worker.id(), stat)
