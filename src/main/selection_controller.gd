class_name SelectionController
extends Node
## Atölyedeki dokunma etkileşimleri:
##   - İşçi seçme ve atama: işçiye (haritada ya da listede) dokun → seçilir, tezgaha dokun →
##     oraya atanır. Boş zemine dokunmak seçimi kaldırır.
##   - Tezgaha dokunma (işçi seçili değilken): adı ve durumu görünür, "Taşı" ile yeri değiştirilir;
##     boş hücreye dokunmak taşır, başka tezgaha dokunmak ikisinin yerini değiştirir.
##   - Makine yerleştirme: depodaki (sağ slottaki) makine sürüklenip boş hücreye bırakılır; ya da
##     slota kısa dokunulunca boş hücreler yanar, birine dokunmak makineyi oraya kurar.
## Görüntü ile sistem arasındaki yapıştırıcıdır; hesap yapmaz.

signal selection_changed(worker_id: StringName)
## Yerleştirme modu açıldı (tür) ya da kapandı (&"").
signal placement_changed(type_id: StringName)
## Tezgah seçildi, seçimi kalktı (&"") ya da taşıma kipi açılıp kapandı.
signal station_changed(station_id: StringName, moving: bool)
## Yerleştirme denemesi başarısız; neden (ör. "Kasada yeterli para yok").
signal placement_failed(reason: String)

var selected: StringName = &""
var placing_type: StringName = &""
var selected_station: StringName = &""
var moving := false
var _session: GameSession
var _workshop: Workshop
var _roster: RosterPanel


func bind(session: GameSession, workshop: Workshop, roster: RosterPanel) -> void:
	_session = session
	_workshop = workshop
	_roster = roster
	workshop.worker_tapped.connect(_on_worker_chosen)
	workshop.station_tapped.connect(_on_station_tapped)
	workshop.floor_tapped.connect(_on_floor_tapped)
	roster.worker_selected.connect(_on_worker_chosen)


func select(worker_id: StringName) -> void:
	if worker_id != &"":
		select_station(&"")
	selected = worker_id
	_workshop.set_selected_worker(worker_id)
	_roster.set_selected(worker_id)
	selection_changed.emit(worker_id)


## Tezgahı seçer (&"" seçimi ve taşıma kipini kapatır).
func select_station(station_id: StringName) -> void:
	if station_id == selected_station and not moving:
		return
	if moving:
		_workshop.set_placement_cells([])
	moving = false
	selected_station = station_id
	_workshop.set_selected_station(station_id)
	station_changed.emit(station_id, false)


## Seçili tezgah için taşıma kipini açar: konabileceği hücreler yanar.
func begin_move() -> void:
	if selected_station == &"":
		return
	moving = true
	_workshop.set_placement_cells(_session.facility.free_cells())
	station_changed.emit(selected_station, true)


func _move_selected_to(cell: Vector2i) -> void:
	var problem := _session.facility.move_problem(selected_station, cell)
	if problem != "":
		placement_failed.emit(problem)
		return
	_session.move_machine(selected_station, cell)
	select_station(&"")


## Makine yerleştirme modunu açar.
func begin_placement(type_id: StringName) -> void:
	select_station(&"")
	if selected != &"":
		select(&"")
	placing_type = type_id
	_workshop.set_placement_cells(_session.facility.free_cells())
	placement_changed.emit(type_id)


## Slottan sürükleme başladı: boş hücreler yanar.
func begin_drag(_type_id: StringName) -> void:
	select_station(&"")
	if selected != &"":
		select(&"")
	cancel_placement()
	_workshop.set_placement_cells(_session.facility.free_cells())


func drag_to(type_id: StringName, screen_position: Vector2) -> void:
	var cell := _workshop.screen_to_cell(screen_position)
	_workshop.set_placement_hover(cell, _inventory_problem(type_id, cell) == "")


## Bırakılan hücreye kurar; olmazsa nedeni bildirilir ve makine depoda kalır.
func drop_at(type_id: StringName, screen_position: Vector2) -> void:
	var cell := _workshop.screen_to_cell(screen_position)
	var problem := _inventory_problem(type_id, cell)
	_workshop.set_placement_cells([])
	if problem != "":
		placement_failed.emit(problem)
		return
	_session.place_from_inventory(type_id, cell)


func _inventory_problem(type_id: StringName, cell: Vector2i) -> String:
	if not _workshop.grid.has_cell(cell):
		return "Atölyenin dışına bırakıldı"
	return _session.facility.placement_problem(type_id, cell)


func cancel_placement() -> void:
	if placing_type == &"":
		return
	placing_type = &""
	_workshop.set_placement_cells([])
	placement_changed.emit(&"")


func _on_worker_chosen(worker_id: StringName) -> void:
	if placing_type != &"":
		return
	if moving:
		# Tezgahın başındaki işçiye dokunmak, tezgaha dokunmak sayılır (yer değiştirme).
		var station_id := _session.workers.workers[worker_id].station_id
		if station_id != &"":
			_on_station_tapped(station_id)
		return
	# Seçili işçiye tekrar dokunmak seçimi kaldırır.
	select(&"" if worker_id == selected else worker_id)


func _on_station_tapped(station_id: StringName) -> void:
	if placing_type != &"":
		placement_failed.emit("Hücre dolu")
		return
	if moving:
		_move_selected_to(_session.facility.placement(station_id).cell)
		return
	if selected == &"":
		select_station(&"" if station_id == selected_station else station_id)
		return
	_session.workers.assign(selected, station_id)
	select(&"")


func _on_floor_tapped(cell: Vector2i) -> void:
	if placing_type != &"":
		var problem := _inventory_problem(placing_type, cell)
		if problem != "":
			placement_failed.emit(problem)
			return
		_session.place_from_inventory(placing_type, cell)
		cancel_placement()
		return
	if moving:
		_move_selected_to(cell)
		return
	select_station(&"")
	if selected != &"":
		select(&"")
