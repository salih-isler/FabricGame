class_name TransportSystem
extends RefCounted
## Tezgahtan çıkan ürünü çalışanlar taşır: sonraki tezgaha, depoya ya da hurda kutusuna.
## Süre mesafeye bağlıdır; bu yüzden tezgahların yerleşimi üretimi etkiler.
##
## Kim taşır (sırayla):
##   1. Tezgahı olmayan (boştaki) en yakın işçi.
##   2. Boştaki işçilerin hepsi yoldaysa tezgahın çıkışı dolana kadar beklenir; boşta kimse
##      yoksa ya da çıkış dolduysa ürünü tezgahın kendi işçisi götürür (tek kişiyse o sırada
##      tezgah durur).
##   3. Tezgahın işçisi yoksa ya da moladaysa işi olmayan başka bir tezgahın işçisi.

## İşçi yeni bir ayağa başladı (görüntü yürütür).
signal leg_started(task: TransportTask)
## İşçi yerine döndü, taşıma bitti.
signal task_finished(worker_id: StringName)

## Etkin görevler, işçi kimliğine göre.
var tasks: Dictionary[StringName, TransportTask] = {}
var _data: GameData
var _facility: FacilitySystem
var _workers: WorkerSystem


func _init(data: GameData, facility: FacilitySystem, workers: WorkerSystem) -> void:
	_data = data
	_facility = facility
	_workers = workers


## Taşıma hızı verilmemişse (0) ürünler eskisi gibi kendiliğinden geçer.
func is_enabled() -> bool:
	return _data.config.transport_cells_per_minute > 0.0


## Bir oyun dakikası: yoldakiler ilerler, bekleyen çıkışlara taşıyıcı bulunur.
func tick_minute(production: ProductionSystem) -> void:
	for worker_id in IdSort.sorted(tasks.keys()):
		var task := tasks[worker_id]
		task.minutes_left -= 1
		_advance(task, production)
	for output in _waiting_outputs(production):
		var station: StationState = output[0]
		var job: ProductionJob = output[1]
		if _needs_storage(job) and not _has_storage_room(production):
			continue
		var carrier := _find_carrier(station, production)
		if carrier != null:
			_start(carrier, job, station.id, worker_cell(carrier), production)


## İşten çıkan işçi elindekini aldığı tezgahın çıkışına bırakmış sayılır.
func cancel(worker_id: StringName, production: ProductionSystem) -> void:
	if not tasks.has(worker_id):
		return
	var task := tasks[worker_id]
	tasks.erase(worker_id)
	if task.leg == TransportTask.Leg.TO_TARGET:
		production.return_output(task.from_station, task.job)


func restore(task: TransportTask) -> void:
	tasks[task.worker_id] = task
	_workers.workers[task.worker_id].hauling = true


## İşçinin durduğu hücre: tezgahı ya da bekleme hücresi (görüntü de aynı kuralı kullanır).
func worker_cell(worker: WorkerState) -> Vector2i:
	if worker.is_assigned():
		return _station_cell(worker.station_id)
	var idle := _data.layout.idle_cells
	if idle.is_empty():
		return _data.layout.output_cell
	return idle[_workers.worker_list().find(worker) % idle.size()]


## Taşınan ürünün bırakılacağı hücre.
func target_cell(job: ProductionJob) -> Vector2i:
	if not job.is_last_step():
		return _station_cell(job.target_station)
	return _data.layout.reject_cell if job.is_defective() else _data.layout.output_cell


func minutes_between(from: Vector2i, to: Vector2i) -> int:
	return ceili(Vector2(to - from).length() / _data.config.transport_cells_per_minute)


func _start(
	worker: WorkerState,
	job: ProductionJob,
	from_station: StringName,
	start_cell: Vector2i,
	production: ProductionSystem
) -> void:
	var task := TransportTask.new(worker.id(), job, from_station)
	task.minutes_left = minutes_between(start_cell, _station_cell(from_station))
	tasks[worker.id()] = task
	worker.hauling = true
	if task.minutes_left > 0:
		leg_started.emit(task)
	else:
		_advance(task, production)


## Süresi biten ayaktan sonrakine geçer.
func _advance(task: TransportTask, production: ProductionSystem) -> void:
	if task.minutes_left > 0:
		return
	var worker := _workers.workers[task.worker_id]
	match task.leg:
		TransportTask.Leg.TO_PICKUP:
			production.pick_up(task.from_station, task.job)
			task.leg = TransportTask.Leg.TO_TARGET
			task.minutes_left = maxi(
				1, minutes_between(_station_cell(task.from_station), target_cell(task.job))
			)
			leg_started.emit(task)
		TransportTask.Leg.TO_TARGET:
			var here := target_cell(task.job)
			production.drop_off(task.from_station, task.job)
			task.leg = TransportTask.Leg.RETURN
			task.minutes_left = maxi(1, minutes_between(here, worker_cell(worker)))
			leg_started.emit(task)
		TransportTask.Leg.RETURN:
			tasks.erase(task.worker_id)
			worker.hauling = false
			task_finished.emit(task.worker_id)


## Taşıyıcı bekleyen ürünler: önce çıkışı dolan tezgahlar, sonra eski işler.
func _waiting_outputs(production: ProductionSystem) -> Array:
	var reserved: Array[ProductionJob] = []
	for task in tasks.values():
		if task.leg == TransportTask.Leg.TO_PICKUP:
			reserved.append(task.job)
	var result: Array = []
	for station_id in IdSort.sorted(production.stations.keys()):
		var station := production.stations[station_id]
		for job in station.outbox:
			if job not in reserved:
				result.append([station, job])
	result.sort_custom(
		func(a: Array, b: Array) -> bool:
			if a[0].blocked != b[0].blocked:
				return a[0].blocked
			return a[1].id < b[1].id
	)
	return result


func _find_carrier(station: StationState, production: ProductionSystem) -> WorkerState:
	var here := _station_cell(station.id)
	var helper := _nearest(here, func(w: WorkerState) -> bool: return not w.is_assigned())
	if helper != null:
		return helper
	if _has_busy_helper() and not station.blocked:
		return null
	# İki kişilik tezgahta ikinci kişi taşır, ilki çalışmayı sürdürür.
	var own := _workers.present_crew(station.id)
	if not own.is_empty():
		return own[-1]
	return _nearest(
		here,
		func(w: WorkerState) -> bool:
			return w.is_assigned() and production.load_of(w.station_id) == 0
	)


func _nearest(cell: Vector2i, accepts: Callable) -> WorkerState:
	var best: WorkerState = null
	var best_distance := INF
	for worker in _workers.worker_list():
		if not _is_available(worker) or not accepts.call(worker):
			continue
		var distance := Vector2(worker_cell(worker) - cell).length()
		if distance < best_distance:
			best = worker
			best_distance = distance
	return best


func _has_busy_helper() -> bool:
	for worker in _workers.worker_list():
		if worker.hauling and not worker.is_assigned():
			return true
	return false


func _is_available(worker: WorkerState) -> bool:
	return not worker.hauling and not worker.is_on_break()


func _needs_storage(job: ProductionJob) -> bool:
	return job.is_last_step() and not job.is_defective()


## Yoldaki ürünler de yer kaplar; yoksa iki işçi aynı son boş yere ürün götürür.
func _has_storage_room(production: ProductionSystem) -> bool:
	if production.storage_capacity < 0:
		return true
	var coming := 0
	for task in tasks.values():
		if task.leg != TransportTask.Leg.RETURN and _needs_storage(task.job):
			coming += 1
	return production.finished.size() + coming < production.storage_capacity


func _station_cell(station_id: StringName) -> Vector2i:
	var placement := _facility.placement(station_id)
	return placement.cell if placement != null else _data.layout.output_cell
