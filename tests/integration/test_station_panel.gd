extends GutTest
## Tezgah penceresi: özellikler, atama kutuları ve çalışan listesinin sırası.

const MAIN_SCENE := preload("res://src/main/main.tscn")

var _main: Node
var _session: GameSession
var _workshop: Workshop
var _panel: StationPanel
var _picker: WorkerPickerDialog


func before_each() -> void:
	Game.settings.tutorial_done = true
	Game.new_game(11)
	Game.intro_pending = false
	_main = MAIN_SCENE.instantiate()
	add_child_autofree(_main)
	_session = Game.session
	_workshop = _main.get_node("Workshop")
	_panel = _main.get_node("UI/StationPanel")
	_picker = _main.get_node("UI/WorkerPickerDialog")


func after_each() -> void:
	Game.session = null


func test_tap_opens_panel_with_empty_slot() -> void:
	_workshop.station_tapped.emit(&"cutting")
	assert_true(_panel.visible)
	assert_eq(_panel.get_node("%Title").text, "Kesim")
	assert_eq(_panel.slot_button(0).text, "+")
	assert_null(_panel.slot_button(1), "Kesim tek kişilik")
	assert_eq(_panel.get_node("%Features").get_child(0).text, "Kesim hızı")
	assert_eq(_panel.get_node("%Features").get_child(1).text, "%100")


func test_panel_fits_on_screen_for_every_machine() -> void:
	# En uzun liste: bütün makineler kurulu, montajdan bütün ürünler geçer.
	for type_id in _session.data.stations:
		if not _session.production.has_type(type_id):
			_session.production.add_station(type_id, type_id)
	for station_id: StringName in [&"cutting", &"sanding", &"assembly", &"painting"]:
		_workshop.station_tapped.emit(station_id)
		await wait_physics_frames(3)
		var area := Rect2(0, 0, 1280, 720)
		var box: Control = _panel.get_node("Panel")
		assert_true(area.encloses(box.get_global_rect()), "%s: %s" % [station_id, box.size])
		assert_true(box.get_global_rect().encloses(_panel.slot_button(0).get_global_rect()))


func test_picking_from_list_assigns() -> void:
	_workshop.station_tapped.emit(&"cutting")
	_panel.slot_button(0).pressed.emit()
	assert_true(UiAnim.is_shown(_picker))
	_picker.row(&"emre").pressed.emit()
	assert_eq(_session.workers.workers[&"emre"].station_id, &"cutting")
	assert_false(UiAnim.is_shown(_picker))
	assert_eq(_panel.slot_button(0).text, "", "Kutuda artık çalışan var")


func test_assigned_workers_are_listed_last() -> void:
	var first := _session.workers.worker_list()[0].id()
	_session.workers.assign(first, &"sanding")
	_picker.open(&"cutting", 0)
	var order := _picker.ordered_workers()
	assert_eq(order.size(), 4, "Bütün çalışanlar listede")
	assert_eq(order[-1].id(), first)
	assert_false(order[0].is_assigned())
	assert_eq(_picker.get_node("%Rows").get_child(-1).name, _picker.row(first).name)


func test_worker_from_other_station_moves() -> void:
	_session.workers.assign(&"emre", &"sanding")
	_picker.open(&"cutting", 0)
	_picker.row(&"emre").pressed.emit()
	assert_eq(_session.workers.workers[&"emre"].station_id, &"cutting")
	assert_null(_session.workers.worker_at(&"sanding"))


func test_filled_slot_can_be_freed() -> void:
	_session.workers.assign(&"emre", &"cutting")
	_picker.open(&"cutting", 0)
	assert_true(_picker.get_node("%FreeButton").visible)
	assert_true(_picker.row(&"emre").disabled)
	_picker.get_node("%FreeButton").pressed.emit()
	assert_false(_session.workers.workers[&"emre"].is_assigned())


func test_two_person_machine_has_two_slots() -> void:
	_session.data.stations[&"cutting"].worker_slots = 2
	_session.workers.assign(&"emre", &"cutting")
	_workshop.station_tapped.emit(&"cutting")
	assert_eq(_panel.slot_button(0).text, "")
	assert_eq(_panel.slot_button(1).text, "+")
	_panel.slot_button(1).pressed.emit()
	_picker.row(&"fatma").pressed.emit()
	assert_eq(_session.workers.crew(&"cutting").size(), 2)
	_session.data.stations[&"cutting"].worker_slots = 1


func test_other_drawer_closes_station_panel() -> void:
	_workshop.station_tapped.emit(&"cutting")
	_main.get_node("UI/SideMenu").tab_button("orders").pressed.emit()
	assert_false(_panel.visible)
	assert_eq(_main.get_node("SelectionController").selected_station, &"")


func test_tapping_machine_body_selects_it() -> void:
	var painting: Station = _workshop.stations[&"painting"]
	watch_signals(_workshop)
	_workshop.handle_tap(painting.global_position + Vector2(10, -45))
	assert_signal_emitted_with_parameters(_workshop, "station_tapped", [&"painting"])
