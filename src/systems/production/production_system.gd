class_name ProductionSystem
extends RefCounted
## İş akışı: ürünler reçetelerindeki istasyonlardan sırayla geçer. Her istasyon aynı anda
## bir iş yapar, diğerleri kuyrukta bekler.
##
## Her dakika üç aşamada işlenir; böylece sonuç istasyonların işlenme sırasından bağımsızdır:
##   1. Çalışan istasyonlar ilerler, biten işler toplanır.
##   2. Biten işler sonraki istasyonun kuyruğuna geçer ya da üretimden çıkar.
##   3. Boştaki istasyonlar kuyruktaki ilk işe başlar (ilerleme bir sonraki dakikada).

signal job_queued(job: ProductionJob, station_id: StringName)
signal job_started(job: ProductionJob, station_id: StringName)
signal job_moved(job: ProductionJob, from_station: StringName, to_station: StringName)
signal job_finished(job: ProductionJob, from_station: StringName)
signal station_progressed(station_id: StringName, ratio: float)

var stations: Dictionary[StringName, StationState] = {}
var finished: Array[ProductionJob] = []
## Verilirse istasyon hızı atanan işçiden gelir; verilmezse her istasyon 1.0 hızda çalışır.
var workers: WorkerSystem
var _data: GameData
var _station_order: Array[StringName] = []
var _next_job_id := 1


func _init(data: GameData) -> void:
	_data = data
	for station_id in data.layout.station_cells:
		if data.stations.has(station_id):
			stations[station_id] = StationState.new(station_id)
	_station_order.assign(stations.keys())
	_station_order.sort()


## Ürünün bütün adımlarındaki istasyonlar atölyede var mı?
func can_produce(product_id: StringName) -> bool:
	if not _data.products.has(product_id):
		return false
	for step in _data.products[product_id].steps:
		if not stations.has(step.station_id):
			return false
	return true


## Bir ürünü üretime alır: reçetenin ilk istasyonunun kuyruğuna girer.
func release(product_id: StringName) -> ProductionJob:
	if not can_produce(product_id):
		push_error("Üretilemeyen ürün: %s" % product_id)
		return null
	var job := ProductionJob.new(_next_job_id, _data.products[product_id])
	_next_job_id += 1
	_enqueue(job)
	_start_idle_stations()
	return job


func tick_minute() -> void:
	var completed: Array[StationState] = []
	for station_id in _station_order:
		var station := stations[station_id]
		if not station.is_busy():
			continue
		var rate := work_rate(station_id)
		if rate <= 0.0:
			continue
		station.progress += rate
		station.busy_minutes += 1
		station_progressed.emit(station_id, station.progress_ratio())
		if station.progress >= station.current.current_step().minutes:
			completed.append(station)
	for station in completed:
		_complete_current(station)
	_start_idle_stations()


## İstasyonun dakikada ne kadar iş çıkardığı. 1.0 = reçetedeki süreyle aynı hız.
func work_rate(station_id: StringName) -> float:
	if workers == null:
		return 1.0
	return workers.station_rate(station_id)


## İstasyonda bekleyen ve çalışılan iş sayısı.
func load_of(station_id: StringName) -> int:
	var station := stations[station_id]
	return station.queue.size() + (1 if station.is_busy() else 0)


func jobs_in_progress() -> int:
	var total := 0
	for station_id in stations:
		total += load_of(station_id)
	return total


func _enqueue(job: ProductionJob) -> void:
	var station := stations[job.current_station_id()]
	station.queue.append(job)
	job_queued.emit(job, station.id)


func _complete_current(station: StationState) -> void:
	var job := station.current
	station.current = null
	station.progress = 0.0
	station_progressed.emit(station.id, 0.0)
	if job.is_last_step():
		finished.append(job)
		job_finished.emit(job, station.id)
	else:
		job.step_index += 1
		job_moved.emit(job, station.id, job.current_station_id())
		_enqueue(job)


func _start_idle_stations() -> void:
	for station_id in _station_order:
		var station := stations[station_id]
		if station.is_busy() or station.queue.is_empty():
			continue
		station.current = station.queue.pop_front()
		station.progress = 0.0
		job_started.emit(station.current, station_id)
