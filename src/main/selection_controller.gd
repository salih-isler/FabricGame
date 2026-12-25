class_name SelectionController
extends Node
## Atölyedeki dokunma etkileşimleri:
##   - İşçi seçme ve atama: işçiye (haritada ya da listede) dokun → seçilir, tezgaha dokun →
##     oraya atanır. Boş zemine dokunmak seçimi kaldırır.
##   - Makine yerleştirme: depodaki (sağ slottaki) makine sürüklenip boş hücreye bırakılır; ya da
##     slota kısa dokunulunca boş hücreler yanar, birine dokunmak makineyi oraya kurar.
## Görüntü ile sistem arasındaki yapıştırıcıdır; hesap yapmaz.

signal selection_changed(worker_id: StringName)
## Yerleştirme modu açıldı (tür) ya da kapandı (&"").
signal placement_changed(type_id: StringName)
## Yerleştirme denemesi başarısız; neden (ör. "Kasada yeterli para yok").
signal placement_failed(reason: String)

var selected: StringName = &""
var placing_type: StringName = &""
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
	selected = worker_id
	_workshop.set_selected_worker(worker_id)
	_roster.set_selected(worker_id)
	selection_changed.emit(worker_id)


## Makine yerleştirme modunu açar.
func begin_placement(type_id: StringName) -> void:
	if selected != &"":
		select(&"")
	placing_type = type_id
	_workshop.set_placement_cells(_session.facility.free_cells())
	placement_changed.emit(type_id)


## Slottan sürükleme başladı: boş hücreler yanar.
func begin_drag(_type_id: StringName) -> void:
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
	# Seçili işçiye tekrar dokunmak seçimi kaldırır.
	select(&"" if worker_id == selected else worker_id)


func _on_station_tapped(station_id: StringName) -> void:
	if placing_type != &"":
		placement_failed.emit("Hücre dolu")
		return
	if selected == &"":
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
	if selected != &"":
		select(&"")
