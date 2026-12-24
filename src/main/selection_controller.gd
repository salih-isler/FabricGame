class_name SelectionController
extends Node
## İşçi seçme ve atama etkileşimi: işçiye (haritada ya da listede) dokun → seçilir,
## sonra tezgaha dokun → oraya atanır. Boş zemine dokunmak seçimi kaldırır.
## Görüntü ile sistem arasındaki yapıştırıcıdır; hesap yapmaz.

signal selection_changed(worker_id: StringName)

var selected: StringName = &""
var _session: GameSession
var _workshop: Workshop
var _roster: RosterPanel


func bind(session: GameSession, workshop: Workshop, roster: RosterPanel) -> void:
	_session = session
	_workshop = workshop
	_roster = roster
	workshop.worker_tapped.connect(_on_worker_chosen)
	workshop.station_tapped.connect(_on_station_tapped)
	workshop.floor_tapped.connect(_on_floor_tapped.unbind(1))
	roster.worker_selected.connect(_on_worker_chosen)


func select(worker_id: StringName) -> void:
	selected = worker_id
	_workshop.set_selected_worker(worker_id)
	_roster.set_selected(worker_id)
	selection_changed.emit(worker_id)


func _on_worker_chosen(worker_id: StringName) -> void:
	# Seçili işçiye tekrar dokunmak seçimi kaldırır.
	select(&"" if worker_id == selected else worker_id)


func _on_station_tapped(station_id: StringName) -> void:
	if selected == &"":
		return
	_session.workers.assign(selected, station_id)
	select(&"")


func _on_floor_tapped() -> void:
	if selected != &"":
		select(&"")
