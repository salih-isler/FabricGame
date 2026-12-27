class_name Workshop
extends Node2D
## Atölye odası: zemini ve duvarları kurar; istasyonları, biten ürün yığınını ve işçileri
## yerleştirir. Sistemleri dinleyerek görüntüyü günceller, dokunmaları sinyale çevirir.
## Hesap yapmaz.

signal worker_tapped(worker_id: StringName)
signal station_tapped(station_id: StringName)
signal floor_tapped(cell: Vector2i)
## Atölye büyüdü; kamera sınırları güncellenmeli.
signal world_resized(rect: Rect2)

const FLOOR_SOURCE_ID := 0
const LIGHT_TILE := Vector2i(0, 0)
const DARK_TILE := Vector2i(1, 0)
const STATION_SCENE := preload("res://src/entities/station/station.tscn")
const PILE_SCENE := preload("res://src/entities/finished_pile/finished_pile.tscn")
const ITEM_SCENE := preload("res://src/entities/product_item/product_item.tscn")
const WORKER_SCENE := preload("res://src/entities/worker/worker.tscn")
## Kamyon mesai bitmeden bu kadar dakika önce rampaya gelir.
const TRUCK_ARRIVE_BEFORE := 40
## Gün sonunda kamyona uçan en fazla koli (görsel).
const MAX_LOADED_BOXES := 8
const BOX_STAGGER := 0.15
## Ön duvarlar içerisi görünsün diye alçak (kesit görünümü).
const FRONT_WALL_HEIGHT := 30.0
## Parmak bu kadar pikselden az kayarsa dokunma sayılır, fazlası kaydırmadır.
const TAP_MAX_DISTANCE := 12.0

## Sahne tek başına açıldığında kullanılan oda boyutu. Oyunda setup() ile
## data/config/game.json içindeki "workshop_size" verilir.
@export var grid_size: Vector2i = Vector2i(12, 10)

var grid: IsoGrid
var stations: Dictionary[StringName, Station] = {}
var workers: Dictionary[StringName, Worker] = {}
var managers: Dictionary[StringName, Worker] = {}
var finished_pile: FinishedPile
var reject_bin: FinishedPile
## Makinelerin etrafından dolaşan yürüyüş yolları.
var pathfinder: GridPathfinder
var truck: CargoTruck
var front_walls: Array[WallSegment] = []
## Fabrikanın mağazaya bakan yan kapısı (ön sağ duvarda bu satır boş).
var side_door_y := 3
var _production: ProductionSystem
var _worker_system: WorkerSystem
var _manager_system: ManagerSystem
var _time: TimeSystem
var _idle_cells: Array[Vector2i] = []
var _data: GameData
var _touch_start := {}
## Yerleştirme ya da taşıma: dokunma hücreye göre değerlendirilir, makine gövdesine göre değil.
var _picking_cell := false
var _transport: TransportSystem

@onready var _floor: TileMapLayer = $Floor
@onready var _walls: WorkshopWalls = $Walls
@onready var _store: StoreArea = $Store
@onready var _outside: OutsideWorld = $Outside
## Makine yerleştirirken boş hücreleri gösterir.
@onready var _placement_overlay: PlacementOverlay = $PlacementOverlay
## Derinlik sıralı (y-sort) katman: istasyonlar, yığın, işçiler.
@onready var _objects: Node2D = $Objects
## Taşınan ürünler; her şeyin üstünde çizilir.
@onready var _moving_items: Node2D = $MovingItems


func _ready() -> void:
	rebuild(grid_size)


## Odayı verideki boyutla kurar; istasyonları ve yığını yerleşim dosyasındaki hücrelere koyar.
func setup(data: GameData) -> void:
	_data = data
	rebuild(data.config.workshop_size)
	_clear_objects()
	_idle_cells = data.layout.idle_cells.duplicate()
	for station_id in data.layout.station_cells:
		if data.stations.has(station_id):
			_add_station(
				data.stations[station_id], data.layout.station_cells[station_id], station_id
			)
	finished_pile = PILE_SCENE.instantiate()
	_objects.add_child(finished_pile)
	finished_pile.position = grid.cell_to_world(data.layout.output_cell)
	reject_bin = PILE_SCENE.instantiate()
	reject_bin.reject = true
	_objects.add_child(reject_bin)
	reject_bin.position = grid.cell_to_world(data.layout.reject_cell)
	truck = CargoTruck.new()
	truck.name = "Truck"
	_objects.add_child(truck)
	_place_truck()
	_build_front_walls()
	_store.setup(grid, _objects)
	_update_paths()


func bind_production(production: ProductionSystem) -> void:
	_production = production
	production.station_progressed.connect(_on_station_progressed)
	production.job_queued.connect(_on_job_queued)
	production.job_started.connect(_on_job_started)
	production.job_moved.connect(_on_job_moved)
	production.job_finished.connect(_on_job_finished)
	production.job_rejected.connect(_on_job_rejected)
	production.station_broken_changed.connect(_on_station_broken_changed)
	production.defect_made.connect(_on_defect_made)
	production.defect_fixed.connect(_on_defect_fixed)
	production.stock_changed.connect(_on_stock_changed)
	production.blocked_changed.connect(_on_blocked_changed)
	production.output_changed.connect(_refresh_station)
	_transport = production.transport
	if _transport != null:
		_transport.leg_started.connect(_on_leg_started)
		_transport.task_finished.connect(_on_haul_finished)
	for station_id in stations:
		_refresh_station(station_id)
		stations[station_id].broken = production.stations[station_id].is_broken()
	finished_pile.set_count(production.finished.size())
	reject_bin.set_count(production.rejected.size())


## Tesisi izler: kayıttan ya da mağazadan gelen makineleri ekler, genişlemede zemini büyütür.
func bind_facility(facility: FacilitySystem) -> void:
	if facility.grid_size != grid_size:
		rebuild(facility.grid_size)
		world_resized.emit(get_world_rect())
	for placement in facility.placements:
		if not stations.has(placement.instance_id):
			_on_machine_placed(placement)
		elif stations[placement.instance_id].cell != placement.cell:
			_move_station(placement)
	facility.machine_placed.connect(_on_machine_placed)
	facility.machine_moved.connect(_on_machine_moved)
	facility.expanded.connect(_on_expanded)


## Yerleştirme modu: boş hücreler vurgulanır. Boş liste modu kapatır.
func set_placement_cells(cells: Array[Vector2i]) -> void:
	_picking_cell = not cells.is_empty()
	_placement_overlay.show_cells(grid, cells)


## Sürüklenen makinenin üzerinde durduğu hücreyi (yeşil: konabilir, kırmızı: konamaz) gösterir.
func set_placement_hover(cell: Vector2i, ok: bool) -> void:
	_placement_overlay.set_hover(cell, ok)


## Ekran noktasının (arayüz koordinatı) atölyedeki hücresi.
func screen_to_cell(screen_position: Vector2) -> Vector2i:
	var world := get_viewport().get_canvas_transform().affine_inverse() * screen_position
	return grid.world_to_cell(to_local(world))


## İşçi karakterlerini oluşturur ve atamaları izler.
func bind_workers(worker_system: WorkerSystem) -> void:
	_worker_system = worker_system
	for worker_state in worker_system.worker_list():
		var worker: Worker = WORKER_SCENE.instantiate()
		_objects.add_child(worker)
		workers[worker_state.id()] = worker
		worker.setup(worker_state.definition, _home_point(worker_state))
		worker.router = route
	worker_system.assignment_changed.connect(_on_assignment_changed)
	worker_system.worker_added.connect(_on_worker_added)
	worker_system.worker_removed.connect(_on_worker_removed)
	worker_system.break_started.connect(_on_worker_condition_changed)
	worker_system.break_ended.connect(_on_worker_condition_changed)
	worker_system.condition_changed.connect(_on_worker_condition_changed)
	for worker_id in workers:
		_on_worker_condition_changed(worker_id)
	for station_id in stations:
		_refresh_station(station_id)
	# Kayıttan dönen oyunda yolda kalan taşımalar.
	if _transport != null:
		for task in _transport.tasks.values():
			_on_leg_started(task)


## Yöneticileri atölyede dolaşan karakterler olarak gösterir.
func bind_managers(manager_system: ManagerSystem) -> void:
	for manager in manager_system.managers:
		_spawn_manager(manager)
	_manager_system = manager_system
	manager_system.manager_hired.connect(_on_manager_hired)
	manager_system.manager_left.connect(_on_manager_left)


func _on_manager_hired(manager_id: StringName) -> void:
	_spawn_manager(_manager_system.get_manager(manager_id))


func _on_manager_left(manager_id: StringName, _reason: String) -> void:
	_despawn(managers, manager_id)


func _spawn_manager(manager: ManagerState) -> void:
	if manager == null or managers.has(manager.id()):
		return
	var view: Worker = WORKER_SCENE.instantiate()
	_objects.add_child(view)
	view.setup(manager.candidate.worker, finished_pile.position + Vector2(-60, 30))
	view.router = route
	view.is_manager = true
	view.patrol_points = _patrol_points()
	view.fade_in()
	managers[manager.id()] = view


func _patrol_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for station in stations.values():
		points.append(station.worker_point() + Vector2(50, 10))
	return points


func _despawn(views: Dictionary, view_id: StringName) -> void:
	if not views.has(view_id):
		return
	var view: Worker = views[view_id]
	views.erase(view_id)
	view.fade_out()


## Saat durduğunda (duraklatma, mesai dışı) işçiler çalışma animasyonunu bırakır.
func bind_time(time: TimeSystem) -> void:
	_time = time
	_walls.bind_time(time)
	time.phase_changed.connect(_refresh_all_stations.unbind(1))
	time.speed_changed.connect(_refresh_all_stations.unbind(1))
	time.minute_passed.connect(_on_minute_for_truck)
	time.phase_changed.connect(_on_phase_for_truck)
	_refresh_all_stations()


func _on_minute_for_truck(minute_of_day: int) -> void:
	if truck != null and minute_of_day >= _time.work_end - TRUCK_ARRIVE_BEFORE:
		truck.arrive()


func _on_phase_for_truck(phase: TimeSystem.Phase) -> void:
	if truck != null and phase == TimeSystem.Phase.MORNING:
		truck.depart()


## Gün sonu sevkiyatı: kamyon yanaşmamışsa gelir, teslim edilen siparişler kadar koli depodan
## kamyona uçar, kamyon gider.
func ship(report: DayReport) -> void:
	if truck == null:
		return
	var count := 0
	for delivery in report.deliveries:
		count += delivery.count
	if not truck.is_docked:
		truck.arrive()
		await truck.docked
	var boxes := mini(count, MAX_LOADED_BOXES)
	for i in boxes:
		if not is_instance_valid(truck):
			return
		_spawn_item(finished_pile.drop_point(), truck.load_point())
		await get_tree().create_timer(BOX_STAGGER).timeout
	truck.depart(0.8)


func _place_truck() -> void:
	if truck == null:
		return
	truck.tile_size = Vector2(grid.tile_size)
	truck.dock_point = _walls.dock_point()
	truck.road_point = _walls.road_point()
	if not truck.visible:
		truck.position = truck.road_point


func rebuild(size: Vector2i) -> void:
	grid_size = size
	grid = IsoGrid.new(_floor.tile_set.tile_size, grid_size)
	_floor.clear()
	for cell in grid.cells():
		var tile := LIGHT_TILE if (cell.x + cell.y) % 2 == 0 else DARK_TILE
		_floor.set_cell(cell, FLOOR_SOURCE_ID, tile)
	_walls.setup(grid)
	_store.setup(grid, _objects)
	var lane_x := WorkshopWalls.DOCK_START_X + (WorkshopWalls.DOCK_WIDTH - 1) / 2.0
	_outside.setup(grid, _store.origin, StoreArea.SIZE, lane_x)
	_build_front_walls()
	_place_truck()
	pathfinder = GridPathfinder.new(grid)
	_update_paths()


## Dünya noktasından noktaya yürüyüş ara noktaları (işçi görünümleri kullanır).
func route(from: Vector2, to: Vector2) -> Array[Vector2]:
	return pathfinder.route(from, to)


## Makine, depo ve hurda hücrelerini yol bulmada engel yapar.
func _update_paths() -> void:
	if pathfinder == null:
		return
	var blocked: Array[Vector2i] = []
	for station in stations.values():
		blocked.append(station.cell)
	for pile in [finished_pile, reject_bin]:
		if pile != null:
			blocked.append(grid.world_to_cell(pile.position))
	pathfinder.set_blocked(blocked)
	var station_cells: Array[Vector2i] = []
	for station in stations.values():
		station_cells.append(station.cell)
	_walls.set_station_cells(station_cells)


## Zemin ve duvarları kapsayan dikdörtgen (kamera sınırı ve sığdırma için).
func get_world_rect() -> Rect2:
	var rect := grid.world_rect()
	for corner in _walls.back_corners():
		rect = rect.expand(corner).expand(corner + Vector2(0, -WorkshopWalls.WALL_HEIGHT))
	rect = rect.expand(_walls.dock_point() + Vector2(0, 60))
	return rect.merge(_store.world_rect())


## Yandaki mağaza: raflar, kasa, müşteriler ve taşıyıcı (depo yığınının yanında bekler).
func bind_retail(retail: RetailSystem, stage: int) -> void:
	var door := Vector2i(grid.size.x - 1, side_door_y)
	_store.factory_door_inside = grid.cell_to_world(door)
	_store.factory_door_outside = grid.cell_to_world(door + Vector2i(1, 0))
	_store.bind(retail, _data, finished_pile.position + Vector2(40, 22), stage)


## Fabrikanın ön iki duvarı, hücre hücre (derinlik sırasına girsin diye). Kargo rampasında ve
## mağazaya bakan yan kapıda boşluk vardır.
func _build_front_walls() -> void:
	for wall in front_walls:
		if is_instance_valid(wall):
			wall.queue_free()
	front_walls.clear()
	if _objects == null or not is_inside_tree():
		return
	# Yan kapı mağazaya bakar: fabrikanın önüne yakın.
	side_door_y = grid.size.y - 2
	var half := Vector2(grid.tile_size) / 2.0
	var dock_end := WorkshopWalls.DOCK_START_X + WorkshopWalls.DOCK_WIDTH
	for x in range(-WorkshopWalls.APRON, grid.size.x):
		if x >= WorkshopWalls.DOCK_START_X and x < dock_end:
			continue
		var c := grid.cell_to_world(Vector2i(x, grid.size.y - 1))
		_add_front_wall(
			c + Vector2(-half.x, 0), c + Vector2(0, half.y), WorkshopWalls.LEFT_WALL_COLOR
		)
	for y in range(-WorkshopWalls.APRON, grid.size.y):
		if y == side_door_y:
			continue
		var c := grid.cell_to_world(Vector2i(grid.size.x - 1, y))
		_add_front_wall(
			c + Vector2(half.x, 0), c + Vector2(0, half.y), WorkshopWalls.RIGHT_WALL_COLOR
		)


func _add_front_wall(a: Vector2, b: Vector2, color: Color) -> void:
	var wall := WallSegment.make(a, b, FRONT_WALL_HEIGHT, color, WorkshopWalls.TOP_CAP_COLOR)
	_objects.add_child(wall)
	front_walls.append(wall)


## Kameranın gezebileceği alan: dışarıdaki dünya dahil.
func get_bounds_rect() -> Rect2:
	return get_world_rect().merge(_outside.world_rect())


func store() -> StoreArea:
	return _store


func get_center() -> Vector2:
	return grid.world_rect().get_center()


## Seçili işçiyi vurgular.
func set_selected_worker(worker_id: StringName) -> void:
	for id in workers:
		workers[id].selected = id == worker_id


## Dokunulan tezgahın adı görünür ve çevresi çizilir; boş kimlik hepsini gizler.
func set_selected_station(station_id: StringName) -> void:
	for id in stations:
		stations[id].selected = id == station_id


## Dünya noktasındaki nesneyi bulup ilgili sinyali yayar. Önce işçiler (önde dururlar).
func handle_tap(world_point: Vector2) -> void:
	for id in workers:
		if workers[id].hit_test(world_point):
			worker_tapped.emit(id)
			return
	var cell := grid.world_to_cell(world_point)
	var station := _station_at(world_point, cell)
	if station != null:
		station_tapped.emit(station.station_id)
		return
	_show_tapped_name(world_point)
	if grid.has_cell(cell):
		floor_tapped.emit(cell)


## Dokunulan tezgah: hücresine ya da (hücre seçilmiyorken) gövdesine; üst üsteyse öndeki.
func _station_at(world_point: Vector2, cell: Vector2i) -> Station:
	var best: Station = null
	for station: Station in stations.values():
		if station.cell == cell:
			return station
		if not _picking_cell and station.hit_test(world_point):
			if best == null or station.position.y > best.position.y:
				best = station
	return best


## Seçilemeyen kişiler (yöneticiler, taşıyıcı, satış görevlisi): dokununca yalnız adı görünür.
func _show_tapped_name(world_point: Vector2) -> void:
	var people: Array[Worker] = []
	people.assign(managers.values())
	people.append_array([_store.carrier, _store.seller])
	for person in people:
		if person != null and person.visible and person.hit_test(world_point):
			person.show_name()
			return


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	var touch := event as InputEventScreenTouch
	if touch.pressed:
		if touch.index == 0:
			_touch_start.clear()
		_touch_start[touch.index] = touch.position
		return
	var start: Variant = _touch_start.get(touch.index)
	_touch_start.erase(touch.index)
	if start == null or not _touch_start.is_empty():
		return
	if (start as Vector2).distance_to(touch.position) <= TAP_MAX_DISTANCE:
		handle_tap(get_canvas_transform().affine_inverse() * touch.position)


func _add_station(definition: StationDef, cell: Vector2i, instance_id: StringName) -> Station:
	var station: Station = STATION_SCENE.instantiate()
	_objects.add_child(station)
	station.tile_size = Vector2(grid.tile_size)
	station.minute_seconds = _data.config.seconds_per_game_minute
	station.setup(definition, cell, grid.cell_to_world(cell), instance_id)
	stations[instance_id] = station
	_update_paths()
	return station


func _clear_objects() -> void:
	for child in _objects.get_children():
		child.queue_free()
	stations.clear()
	workers.clear()
	finished_pile = null
	reject_bin = null


## İşçinin durması gereken yer: atandıysa tezgahının önü, değilse sıradaki bekleme hücresi.
func _home_point(worker_state: WorkerState) -> Vector2:
	if worker_state.is_assigned() and stations.has(worker_state.station_id):
		return stations[worker_state.station_id].worker_point(worker_state.slot)
	var index := _worker_system.worker_list().find(worker_state)
	if _idle_cells.is_empty():
		return finished_pile.position
	return grid.cell_to_world(_idle_cells[index % _idle_cells.size()])


func _refresh_station(station_id: StringName) -> void:
	if not stations.has(station_id) or _production == null:
		return
	var state := _production.stations[station_id]
	var clock_running := _time == null or _time.is_running()
	var running := state.is_busy() and clock_running and not state.is_broken()
	stations[station_id].set_job(state.current)
	stations[station_id].set_progress(state.progress_ratio(), state.is_busy())
	stations[station_id].set_queue_count(state.queue.size())
	stations[station_id].set_items(state.queue, state.outbox)
	if _worker_system != null:
		var present := _worker_system.present_crew(station_id)
		for member in _worker_system.crew(station_id):
			if not workers.has(member.id()):
				continue
			var at_work := state.is_busy() and clock_running and not member.hauling
			# Makinenin başında iki kişi varsa herkes kendi ucunda, kendi işini yapar.
			var role := member.slot if present.size() > 1 else -1
			workers[member.id()].set_working(at_work, stations[station_id], member.slot, role)
		running = running and not present.is_empty()
	stations[station_id].running = running


func _refresh_all_stations() -> void:
	var clock_running := _time == null or _time.is_running()
	var scale_now := float(_time.speed) if _time != null else 1.0
	var paused := _time != null and _time.phase == TimeSystem.Phase.WORKDAY and not clock_running
	for worker in workers.values():
		worker.time_scale = scale_now if clock_running else 0.0
		worker.frozen = paused
	for station_id in stations:
		stations[station_id].time_scale = scale_now if clock_running else 0.0
		_refresh_station(station_id)


func _spawn_item(from: Vector2, to: Vector2) -> ProductItem:
	var item: ProductItem = ITEM_SCENE.instantiate()
	_moving_items.add_child(item)
	item.travel(from, to)
	return item


func _on_assignment_changed(
	worker_id: StringName, station_id: StringName, previous: StringName
) -> void:
	var worker := workers[worker_id]
	worker.set_working(false)
	var state := _worker_system.workers[worker_id]
	# Elinde ürün olan önce onu bırakır; dönüş yolu yeni yerine göre kurulur.
	if _is_delivering(worker_id):
		return
	var look := stations[station_id].global_position if stations.has(station_id) else Vector2.INF
	worker.walk_to(_home_point(state), look)
	_refresh_station(station_id)
	_refresh_station(previous)


func _on_machine_placed(placement: MachinePlacement) -> void:
	if stations.has(placement.instance_id) or not _data.stations.has(placement.type_id):
		return
	var station := _add_station(
		_data.stations[placement.type_id], placement.cell, placement.instance_id
	)
	station.appear()
	_refresh_station(placement.instance_id)


func _on_machine_moved(placement: MachinePlacement) -> void:
	_move_station(placement)
	if _worker_system == null:
		return
	var station := stations[placement.instance_id]
	for member in _worker_system.crew(placement.instance_id):
		if not member.hauling:
			workers[member.id()].walk_to(station.worker_point(member.slot), station.global_position)


func _move_station(placement: MachinePlacement) -> void:
	var station := stations[placement.instance_id]
	station.cell = placement.cell
	station.position = grid.cell_to_world(placement.cell)
	_update_paths()
	for manager in managers.values():
		manager.patrol_points = _patrol_points()


## İşçi bir ürünü almaya ya da götürmeye gidiyor mu (dönüş yolu hariç)?
func _is_delivering(worker_id: StringName) -> bool:
	if _transport == null or not _transport.tasks.has(worker_id):
		return false
	return _transport.tasks[worker_id].leg != TransportTask.Leg.RETURN


## Taşıma ayağı: işçi, oyun saatinin hesapladığı sürede hedefe yürür.
func _on_leg_started(task: TransportTask) -> void:
	if not workers.has(task.worker_id):
		return
	var worker := workers[task.worker_id]
	worker.set_working(false)
	var target := Vector2.ZERO
	var look := Vector2.INF
	match task.leg:
		TransportTask.Leg.TO_PICKUP:
			worker.carry_job(null)
			target = stations[task.from_station].output_point()
			look = stations[task.from_station].global_position
		TransportTask.Leg.TO_TARGET:
			worker.carry_job(task.job)
			if task.job.is_last_step():
				var pile := reject_bin if task.job.is_defective() else finished_pile
				target = pile.position + Vector2(-46, 14)
				look = pile.position
			else:
				target = stations[task.job.target_station].input_point()
				look = stations[task.job.target_station].global_position
		TransportTask.Leg.RETURN:
			worker.carry_job(null)
			var state := _worker_system.workers[task.worker_id]
			target = _home_point(state)
			if stations.has(state.station_id):
				look = stations[state.station_id].global_position
	worker.walk_timed(target, task.minutes_left * _data.config.seconds_per_game_minute, look)


func _on_haul_finished(worker_id: StringName) -> void:
	_refresh_station(_worker_system.workers[worker_id].station_id)


func _on_expanded(stage: int, new_size: Vector2i) -> void:
	rebuild(new_size)
	_store.set_stage(stage)
	world_resized.emit(get_world_rect())


func _on_stock_changed() -> void:
	finished_pile.set_count(_production.finished.size())


func _on_blocked_changed(station_id: StringName, is_blocked: bool) -> void:
	if stations.has(station_id):
		stations[station_id].blocked = is_blocked


func _on_worker_added(worker_id: StringName) -> void:
	var state := _worker_system.workers[worker_id]
	var view: Worker = WORKER_SCENE.instantiate()
	_objects.add_child(view)
	workers[worker_id] = view
	view.setup(state.definition, _home_point(state))
	view.router = route
	view.fade_in()
	_on_worker_condition_changed(worker_id)


func _on_worker_removed(worker_id: StringName) -> void:
	_despawn(workers, worker_id)


func _on_worker_condition_changed(worker_id: StringName) -> void:
	if not _worker_system.workers.has(worker_id) or not workers.has(worker_id):
		return
	var state := _worker_system.workers[worker_id]
	workers[worker_id].set_condition(state.fatigue, state.morale, state.is_on_break())
	_refresh_station(state.station_id)


func _on_defect_made(_job: ProductionJob, defect: ProductDefect) -> void:
	if workers.has(defect.worker_id):
		workers[defect.worker_id].show_bubble(Worker.Bubble.DEFECT)


func _on_defect_fixed(_job: ProductionJob, _defect: ProductDefect, station_id: StringName) -> void:
	if _worker_system == null:
		return
	for fixer in _worker_system.crew(station_id):
		if WorkerSystem.TRAIT_FIXES_OTHERS in fixer.definition.traits and workers.has(fixer.id()):
			workers[fixer.id()].show_bubble(Worker.Bubble.FIXED)


func _on_station_broken_changed(station_id: StringName, is_broken: bool) -> void:
	if stations.has(station_id):
		stations[station_id].broken = is_broken


func _on_station_progressed(station_id: StringName, _ratio: float) -> void:
	_refresh_station(station_id)


func _on_job_queued(_job: ProductionJob, station_id: StringName) -> void:
	_refresh_station(station_id)


func _on_job_started(_job: ProductionJob, station_id: StringName) -> void:
	_refresh_station(station_id)


func _on_job_moved(job: ProductionJob, from_station: StringName, to_station: StringName) -> void:
	_refresh_station(from_station)
	if _production.uses_carriers():
		return
	var item := _spawn_item(stations[from_station].top_point(), stations[to_station].top_point())
	item.show_job(job)


func _on_job_finished(job: ProductionJob, from_station: StringName) -> void:
	_refresh_station(from_station)
	if _production.uses_carriers():
		finished_pile.set_count(_production.finished.size())
		return
	var item := _spawn_item(stations[from_station].top_point(), finished_pile.drop_point())
	item.show_job(job)
	item.arrived.connect(func() -> void: finished_pile.set_count(_production.finished.size()))


func _on_job_rejected(job: ProductionJob, from_station: StringName) -> void:
	_refresh_station(from_station)
	if _production.uses_carriers():
		reject_bin.set_count(_production.rejected.size())
		return
	var item := _spawn_item(stations[from_station].top_point(), reject_bin.drop_point())
	item.show_job(job)
	item.color = ProductItem.DEFECT_COLOR
	item.arrived.connect(func() -> void: reject_bin.set_count(_production.rejected.size()))
