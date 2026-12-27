class_name ProductionSystem
extends RefCounted
## İş akışı: ürünler reçetelerindeki istasyon türlerinden sırayla geçer. Aynı türden birden
## fazla makine varsa iş, o türün en az dolu makinesine gider (ikinci hat). Her makine aynı
## anda bir iş yapar, diğerleri kuyrukta bekler.
##
## Her dakika üç aşamada işlenir; böylece sonuç makinelerin işlenme sırasından bağımsızdır:
##   1. Çalışan makineler ilerler, biten işler toplanır.
##   2. Biten işler sonraki türün kuyruğuna geçer ya da üretimden çıkar. Depo doluysa son
##      adımı biten ürün makinede bekler (makine tıkanır).
##   3. Boştaki makineler kuyruktaki ilk işe başlar (ilerleme bir sonraki dakikada).
##
## transport verilirse biten iş kendiliğinden geçmez: makinenin çıkışında bekler, bir çalışan
## alıp götürür. Çıkış dolarsa makine yeni işe başlamaz.

signal job_queued(job: ProductionJob, station_id: StringName)
signal job_started(job: ProductionJob, station_id: StringName)
signal job_moved(job: ProductionJob, from_station: StringName, to_station: StringName)
signal job_finished(job: ProductionJob, from_station: StringName)
signal station_progressed(station_id: StringName, ratio: float)
## Son istasyondan hatalı çıkan ürün hatalı ürün kutusuna gider.
signal job_rejected(job: ProductionJob, from_station: StringName)
signal defect_made(job: ProductionJob, defect: ProductDefect)
## Biten ürün stoğu değişti (teslimat sonrası).
signal stock_changed
## Makinenin çıkışında bekleyen ürünler değişti (taşıma açıkken).
signal output_changed(station_id: StringName)
## İstasyon arızalandı ya da tamir edildi.
signal station_broken_changed(station_id: StringName, broken: bool)
signal defect_fixed(job: ProductionJob, defect: ProductDefect, station_id: StringName)
signal station_added(station_id: StringName)
## Depo doldu ya da yer açıldı; tıkanan makinelerin durumu değişti.
signal blocked_changed(station_id: StringName, blocked: bool)

var stations: Dictionary[StringName, StationState] = {}
var finished: Array[ProductionJob] = []
var rejected: Array[ProductionJob] = []
## Hata zarları için; oturum kendi tohumlu üretecini verir.
var rng := RandomNumberGenerator.new()
## Verilirse istasyon hızı atanan işçiden gelir; verilmezse her istasyon 1.0 hızda çalışır.
var workers: WorkerSystem
## Verilirse ürünleri makineler arasında çalışanlar taşır.
var transport: TransportSystem
## Çalışanların elindeki ürünler.
var in_transit: Array[ProductionJob] = []
## Depoda tutulabilecek en fazla sağlam ürün; negatifse sınırsız (görev 3.3).
var storage_capacity: int = -1
var _data: GameData
var _station_order: Array[StringName] = []
var _next_job_id := 1


func _init(data: GameData) -> void:
	_data = data
	for type_id in data.layout.station_cells:
		if data.stations.has(type_id):
			stations[type_id] = StationState.new(type_id, type_id)
	_station_order = IdSort.sorted(stations.keys())


## Yeni bir makine ekler (mağazadan alınan).
func add_station(instance_id: StringName, type_id: StringName) -> void:
	if stations.has(instance_id) or not _data.stations.has(type_id):
		return
	stations[instance_id] = StationState.new(instance_id, type_id)
	_station_order = IdSort.sorted(stations.keys())
	station_added.emit(instance_id)
	_start_idle_stations()


## Bir türün makineleri, kimliğe göre sıralı.
func stations_of_type(type_id: StringName) -> Array[StationState]:
	var result: Array[StationState] = []
	for station_id in _station_order:
		if stations[station_id].type_id == type_id:
			result.append(stations[station_id])
	return result


func has_type(type_id: StringName) -> bool:
	return not stations_of_type(type_id).is_empty()


## Ürünün bütün adımlarındaki istasyon türleri atölyede var mı?
func can_produce(product_id: StringName) -> bool:
	if not _data.products.has(product_id):
		return false
	for step in _data.products[product_id].steps:
		if not has_type(step.station_id):
			return false
	return true


## Bir ürünü üretime alır: reçetenin ilk istasyon türünün kuyruğuna girer.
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
	_release_blocked()
	var completed: Array[StationState] = []
	for station_id in _station_order:
		var station := stations[station_id]
		if station.is_broken():
			station.downtime_left -= 1
			if not station.is_broken():
				station_broken_changed.emit(station_id, false)
			continue
		if not station.is_busy() or station.blocked:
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
	if uses_carriers():
		transport.tick_minute(self)
	_start_idle_stations()


## Ürünleri çalışanlar mı taşıyor? İşçi sistemi yoksa taşıyacak kimse de yoktur.
func uses_carriers() -> bool:
	return transport != null and workers != null and transport.is_enabled()


## Çalışan ürünü makinenin çıkışından alır; gideceği makine o an en az dolu olandır.
func pick_up(station_id: StringName, job: ProductionJob) -> void:
	var station := stations[station_id]
	station.outbox.erase(job)
	job.target_station = &""
	if not job.is_last_step():
		job.target_station = _least_loaded(job.next_station_type()).id
	in_transit.append(job)
	refresh_output(station_id)


## Çalışan ürünü götürdüğü yere bırakır: sonraki makinenin kuyruğu, depo ya da hurda kutusu.
func drop_off(from_station: StringName, job: ProductionJob) -> void:
	in_transit.erase(job)
	if job.is_last_step():
		_leave_production(job, from_station)
		return
	var target := stations[job.target_station]
	job.target_station = &""
	job.step_index += 1
	target.queue.append(job)
	job_queued.emit(job, target.id)
	job_moved.emit(job, from_station, target.id)


## Taşınamayan ürün alındığı makinenin çıkışına döner.
func return_output(station_id: StringName, job: ProductionJob) -> void:
	in_transit.erase(job)
	job.target_station = &""
	stations[station_id].outbox.append(job)
	refresh_output(station_id)


## Çıkıştaki ürün sayısına göre makinenin tıkanıp tıkanmadığını günceller.
func refresh_output(station_id: StringName) -> void:
	var station := stations[station_id]
	_set_blocked(station, station.outbox.size() >= _data.config.transport_output_limit)
	output_changed.emit(station_id)


## İstasyonun dakikada ne kadar iş çıkardığı. 1.0 = reçetedeki süreyle aynı hız.
func work_rate(station_id: StringName) -> float:
	if workers == null:
		return 1.0
	return workers.station_rate(station_id)


## Makineyi belirtilen iş dakikası boyunca durdurur (arıza). Tür adı verilirse o türün ilk
## makinesi durur.
func break_station(station_id: StringName, minutes: int) -> void:
	if not stations.has(station_id):
		var of_type := stations_of_type(station_id)
		if of_type.is_empty():
			return
		station_id = of_type[0].id
	stations[station_id].downtime_left = maxi(stations[station_id].downtime_left, minutes)
	station_broken_changed.emit(station_id, true)


## İstasyonda bekleyen ve çalışılan iş sayısı.
func load_of(station_id: StringName) -> int:
	var station := stations[station_id]
	return station.queue.size() + (1 if station.is_busy() else 0)


## Stoktaki (biten, sağlam) belirli üründen adet.
func finished_count(product_id: StringName) -> int:
	var total := 0
	for job in finished:
		if job.product.id == product_id:
			total += 1
	return total


func is_storage_full() -> bool:
	return storage_capacity >= 0 and finished.size() >= storage_capacity


## Stoktan en fazla max_count adet ürün çıkarır (teslimat); çıkarılan adedi döndürür.
func take_finished(product_id: StringName, max_count: int) -> int:
	var taken := 0
	for job in finished.duplicate():
		if taken >= max_count:
			break
		if job.product.id == product_id:
			finished.erase(job)
			taken += 1
	if taken > 0:
		stock_changed.emit()
		_release_blocked()
	return taken


func jobs_in_progress() -> int:
	var total := 0
	for station_id in stations:
		total += load_of(station_id) + stations[station_id].outbox.size()
	return total + in_transit.size()


## Bir ürünün üretimde (kuyrukta ya da makinede) kaç tanesi var.
func in_production_count(product_id: StringName) -> int:
	var total := 0
	for station in stations.values():
		if station.current != null and station.current.product.id == product_id:
			total += 1
		for job in station.queue + station.outbox:
			if job.product.id == product_id:
				total += 1
	for job in in_transit:
		if job.product.id == product_id:
			total += 1
	return total


## İşi, adımının türündeki en az dolu makinenin kuyruğuna koyar.
func _enqueue(job: ProductionJob) -> void:
	var target := _least_loaded(job.current_station_type())
	target.queue.append(job)
	job_queued.emit(job, target.id)


## Türün en az dolu makinesi; yolda olan ürünler de sayılır.
func _least_loaded(type_id: StringName) -> StationState:
	var best: StationState = null
	var best_load := 0
	for station in stations_of_type(type_id):
		var station_load := load_of(station.id)
		for job in in_transit:
			if job.target_station == station.id:
				station_load += 1
		if best == null or station_load < best_load:
			best = station
			best_load = station_load
	return best


## Son adımı biten ürün: hatalıysa hurdaya, değilse depoya.
func _leave_production(job: ProductionJob, from_station: StringName) -> void:
	if job.is_defective():
		rejected.append(job)
		job_rejected.emit(job, from_station)
	else:
		finished.append(job)
		job_finished.emit(job, from_station)


func _complete_current(station: StationState) -> void:
	var job := station.current
	station.current = null
	station.progress = 0.0
	station_progressed.emit(station.id, 0.0)
	_roll_quality(job, station)
	if uses_carriers():
		station.outbox.append(job)
		refresh_output(station.id)
	elif job.is_last_step():
		if not job.is_defective() and is_storage_full():
			# Depo dolu: sağlam ürün makinede bekler, yer açılınca bırakılır.
			station.current = job
			station.progress = job.current_step().minutes
			_set_blocked(station, true)
		else:
			_leave_production(job, station.id)
	else:
		job.step_index += 1
		var next_type := job.current_station_type()
		_enqueue(job)
		job_moved.emit(job, station.id, _queued_station_of(job, next_type))


func _queued_station_of(job: ProductionJob, type_id: StringName) -> StringName:
	for station in stations_of_type(type_id):
		if job in station.queue:
			return station.id
	return stations_of_type(type_id)[0].id


## Depoda yer açıldıysa tıkanan makinelerdeki ürünleri bırakır.
func _release_blocked() -> void:
	for station_id in _station_order:
		var station := stations[station_id]
		if not station.blocked or station.current == null or is_storage_full():
			continue
		var job := station.current
		station.current = null
		station.progress = 0.0
		_set_blocked(station, false)
		station_progressed.emit(station.id, 0.0)
		finished.append(job)
		job_finished.emit(job, station.id)


func _set_blocked(station: StationState, value: bool) -> void:
	if station.blocked != value:
		station.blocked = value
		blocked_changed.emit(station.id, value)


## Adım bitince: önce (varsa) gelen bir hata düzeltilir, sonra bu adımda hata olup olmadığı atılır.
func _roll_quality(job: ProductionJob, station: StationState) -> void:
	if workers == null:
		return
	if job.is_defective() and rng.randf() < workers.fix_chance(station.id):
		var fixed: ProductDefect = job.defects.pop_back()
		defect_fixed.emit(job, fixed, station.id)
	if rng.randf() < workers.defect_chance(station.id):
		var definition := _data.stations[station.type_id]
		var description := definition.defects[rng.randi() % definition.defects.size()]
		var worker_id := workers.defect_maker(station.id, rng)
		var defect := ProductDefect.new(station.type_id, description, worker_id)
		job.defects.append(defect)
		defect_made.emit(job, defect)


func _start_idle_stations() -> void:
	for station_id in _station_order:
		var station := stations[station_id]
		if station.is_busy() or station.blocked or station.queue.is_empty():
			continue
		station.current = station.queue.pop_front()
		station.progress = 0.0
		job_started.emit(station.current, station_id)
