extends GutTest
## Tezgaha dokunma: ad yalnız seçiliyken görünür, "Taşı" ile yer değişir; işçi ürünü elinde taşır.

const MAIN_SCENE := preload("res://src/main/main.tscn")

var _main: Node
var _session: GameSession
var _workshop: Workshop
var _selection: SelectionController


func before_each() -> void:
	Game.settings.tutorial_done = true
	Game.new_game(11)
	Game.intro_pending = false
	_main = MAIN_SCENE.instantiate()
	add_child_autofree(_main)
	_session = Game.session
	_workshop = _main.get_node("Workshop")
	_selection = _main.get_node("SelectionController")


func after_each() -> void:
	Game.session = null


func _name_visible(station_id: StringName) -> bool:
	return _workshop.stations[station_id].get_node("NameLabel").visible


func test_name_only_visible_when_tapped() -> void:
	for station_id in _workshop.stations:
		assert_false(_name_visible(station_id))
	_workshop.station_tapped.emit(&"cutting")
	assert_true(_name_visible(&"cutting"))
	assert_false(_name_visible(&"sanding"))
	assert_true(_main.get_node("UI/StationPanel").visible)
	assert_false(_main.get_node("UI/PlacementBanner").visible, "Şerit yalnız taşırken")
	_workshop.floor_tapped.emit(Vector2i(0, 0))
	assert_false(_name_visible(&"cutting"))
	assert_false(_main.get_node("UI/StationPanel").visible)


func test_worker_name_only_visible_when_tapped() -> void:
	var murat: Label = _workshop.workers[&"murat"].get_node("NameLabel")
	var fatma: Label = _workshop.workers[&"fatma"].get_node("NameLabel")
	assert_false(murat.visible)
	_workshop.worker_tapped.emit(&"murat")
	assert_true(murat.visible)
	assert_false(fatma.visible)
	_workshop.worker_tapped.emit(&"fatma")
	assert_false(murat.visible)
	assert_true(fatma.visible)


func test_carrier_name_shows_briefly_when_tapped() -> void:
	var carrier := _workshop.store().carrier
	var label: Label = carrier.get_node("NameLabel")
	assert_false(label.visible)
	_workshop.handle_tap(carrier.global_position + Vector2(0, -Worker.BODY_HEIGHT / 2.0))
	assert_true(label.visible)
	carrier._process(Worker.NAME_SECONDS + 0.1)
	assert_false(label.visible)


func test_move_button_moves_station() -> void:
	var target := _session.facility.free_cells()[0]
	_workshop.station_tapped.emit(&"cutting")
	_main.get_node("UI/StationPanel").get_node("%MoveButton").pressed.emit()
	assert_true(_main.get_node("UI/PlacementBanner").visible)
	assert_false(_main.get_node("UI/StationPanel").visible)
	_workshop.floor_tapped.emit(target)
	assert_eq(_session.facility.placement(&"cutting").cell, target)
	assert_eq(_workshop.stations[&"cutting"].position, _workshop.grid.cell_to_world(target))
	assert_false(_selection.moving)


func test_tap_without_move_button_does_not_move() -> void:
	var before := _session.facility.placement(&"cutting").cell
	_workshop.station_tapped.emit(&"cutting")
	_workshop.floor_tapped.emit(_session.facility.free_cells()[0])
	assert_eq(_session.facility.placement(&"cutting").cell, before)


func test_tapping_other_station_swaps() -> void:
	var a := _session.facility.placement(&"cutting").cell
	var b := _session.facility.placement(&"assembly").cell
	_workshop.station_tapped.emit(&"cutting")
	_selection.begin_move()
	_workshop.station_tapped.emit(&"assembly")
	assert_eq(_session.facility.placement(&"cutting").cell, b)
	assert_eq(_session.facility.placement(&"assembly").cell, a)


func test_worker_carries_product_in_hand() -> void:
	_session.workers.assign(&"murat", &"cutting")
	_session.workers.assign(&"fatma", &"sanding")
	_session.workers.assign(&"emre", &"assembly")
	_session.workers.assign(&"hasan_usta", &"painting")
	_session.start_day()
	_session.release_product(&"chair")
	var guard := 0
	while _session.production.in_transit.is_empty() and guard < 300:
		_session.tick_minute()
		guard += 1
	var view: Worker = _workshop.workers[&"murat"]
	assert_true(view.carrying)
	assert_eq(view.carried_look[0], &"chair")
	assert_true(view.is_moving())
	guard = 0
	while _session.production.transport.tasks.has(&"murat") and guard < 60:
		_session.tick_minute()
		guard += 1
	assert_false(view.carrying)


func test_paused_carrier_stands_still() -> void:
	var view: Worker = _workshop.workers[&"murat"]
	view.time_scale = 0.0
	var start := view.position
	view.walk_timed(start + Vector2(200, 0), 2.0)
	for i in 10:
		view._process(0.1)
	assert_eq(view.position, start)
	view.time_scale = 4.0
	for i in 6:
		view._process(0.1)
	assert_almost_eq(view.position.x, start.x + 200.0, 1.0)
