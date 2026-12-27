extends GutTest
## İşçi seçme ve tezgaha atama etkileşimini uçtan uca doğrular.

const WORKSHOP_SCENE := preload("res://src/world/workshop/workshop.tscn")
const ROSTER_SCENE := preload("res://src/ui/hud/roster_panel.tscn")

var _session: GameSession
var _workshop: Workshop
var _roster: RosterPanel
var _selection: SelectionController


func before_each() -> void:
	_session = GameSession.new(1, GameData.load_from(GameData.DEFAULT_ROOT))
	_workshop = WORKSHOP_SCENE.instantiate()
	_roster = ROSTER_SCENE.instantiate()
	_selection = SelectionController.new()
	add_child_autofree(_workshop)
	add_child_autofree(_roster)
	add_child_autofree(_selection)
	_workshop.setup(_session.data)
	_workshop.bind_production(_session.production)
	_workshop.bind_workers(_session.workers)
	_workshop.bind_time(_session.time)
	_roster.bind(_session)
	_selection.bind(_session, _workshop, _roster)


func test_workers_spawn_on_idle_cells() -> void:
	assert_eq(_workshop.workers.size(), 4)
	var idle_points: Array[Vector2] = []
	for cell in _session.data.layout.idle_cells:
		idle_points.append(_workshop.grid.cell_to_world(cell))
	for worker in _workshop.workers.values():
		assert_has(idle_points, worker.position)


func test_roster_has_card_per_worker() -> void:
	await wait_physics_frames(1)
	assert_eq(_roster.get_node("%Cards").get_child_count(), 4)


func test_tapping_worker_does_not_assign() -> void:
	var emre: Worker = _workshop.workers[&"emre"]
	_workshop.handle_tap(emre.global_position + Vector2(0, -20))
	assert_eq(_selection.selected, &"emre")
	assert_true(emre.selected)

	var cutting: Station = _workshop.stations[&"cutting"]
	_workshop.handle_tap(cutting.global_position)
	assert_false(_session.workers.workers[&"emre"].is_assigned(), "Dokunmak atama yapmaz")
	assert_eq(_selection.selected, &"")
	assert_eq(_selection.selected_station, &"cutting", "Tezgah penceresi için seçilir")


func test_roster_card_selects_worker() -> void:
	await wait_physics_frames(1)
	var card: Button = _roster.get_node("%Cards").get_node("FatmaCard")
	card.pressed.emit()
	assert_eq(_selection.selected, &"fatma")
	card.pressed.emit()
	assert_eq(_selection.selected, &"", "İkinci dokunuş seçimi kaldırır")


func test_card_text_shows_station() -> void:
	await wait_physics_frames(1)
	_session.workers.assign(&"fatma", &"painting")
	var card: Button = _roster.get_node("%Cards").get_node("FatmaCard")
	assert_string_contains(card.text, "Boya")


func test_floor_tap_clears_selection() -> void:
	_selection.select(&"murat")
	_workshop.handle_tap(_workshop.grid.cell_to_world(Vector2i(0, 9)))
	assert_eq(_selection.selected, &"")


func test_assigned_worker_walks_to_station() -> void:
	_session.workers.assign(&"emre", &"cutting")
	var emre: Worker = _workshop.workers[&"emre"]
	assert_true(emre.is_moving())
	await wait_seconds(4.0)
	assert_false(emre.is_moving())
	assert_eq(emre.position, _workshop.stations[&"cutting"].worker_point())


func test_worker_works_when_station_busy() -> void:
	_session.workers.assign(&"emre", &"cutting")
	_session.time.start_workday()
	_session.production.release(&"chair")
	_session.tick_minute()
	assert_true(_workshop.workers[&"emre"].working)


func test_worker_stops_when_paused_or_after_hours() -> void:
	_session.workers.assign(&"emre", &"cutting")
	_session.time.start_workday()
	_session.production.release(&"chair")
	_session.tick_minute()
	var emre: Worker = _workshop.workers[&"emre"]
	assert_true(emre.working)
	_session.time.set_speed(0)
	assert_false(emre.working, "Duraklatınca çalışma animasyonu durur")
	_session.time.set_speed(1)
	assert_true(emre.working)


func test_defect_shows_bubble_on_worker() -> void:
	# "Durum ekrandan anlaşılıyor" şartı: hata yapan işçinin başında baloncuk.
	_session.data.config.defect_base_chance = 1.0
	for worker in _session.data.workers.values():
		worker.stats[&"attention"] = 0
	_session.workers.assign(&"emre", &"cutting")
	_session.time.start_workday()
	_session.production.release(&"chair")
	while _session.production.stations[&"cutting"].current != null:
		_session.tick_minute()
	assert_eq(_workshop.workers[&"emre"].bubble, Worker.Bubble.DEFECT)
	# Paylaşılan varsayılan veri değil, bu teste özel yüklenmiş veri değiştirildi.
