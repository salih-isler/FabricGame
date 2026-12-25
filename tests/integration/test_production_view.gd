extends GutTest
## Atölye görüntüsü ve üretim panelinin ProductionSystem ile birlikte çalıştığını doğrular.

const WORKSHOP_SCENE := preload("res://src/world/workshop/workshop.tscn")
const PANEL_SCENE := preload("res://src/ui/hud/production_panel.tscn")

var _session: GameSession
var _workshop: Workshop
var _panel: ProductionPanel


func before_each() -> void:
	_session = GameSession.new(1, GameData.load_from(GameData.DEFAULT_ROOT))
	# Görüntü testleri işçiden bağımsız: her istasyon reçete hızında çalışsın.
	_session.production.workers = null
	# Depo sayısı ölçülüyor: taşıyıcı ürünleri mağazaya götürmesin.
	_session.data.config.retail_shelf_capacity = 0
	_workshop = WORKSHOP_SCENE.instantiate()
	_panel = PANEL_SCENE.instantiate()
	add_child_autofree(_workshop)
	add_child_autofree(_panel)
	_workshop.setup(_session.data)
	_workshop.bind_production(_session.production)
	_panel.bind(_session)
	_session.time.start_workday()


func test_panel_has_button_per_product() -> void:
	var buttons := _panel.get_node("%ProductButtons")
	await wait_physics_frames(1)
	var producible := 0
	for product_id in _session.data.products:
		if _session.production.can_produce(product_id):
			producible += 1
	assert_eq(buttons.get_child_count(), producible, "Yalnız üretilebilen ürünlerin düğmesi")
	assert_eq(producible, 2, "Başlangıçta sandalye ve masa")


func test_panel_button_releases_product() -> void:
	await wait_physics_frames(1)
	var button: Button = _panel.get_node("%ProductButtons").get_node("ChairButton")
	button.pressed.emit()
	assert_eq(_session.production.jobs_in_progress(), 1)
	assert_eq(_panel.get_node("%InProgressValue").text, "1")


func test_station_shows_progress_and_queue() -> void:
	_session.production.release(&"chair")
	_session.production.release(&"chair")
	for i in 20:
		_session.tick_minute()
	var cutting: Station = _workshop.stations[&"cutting"]
	assert_true(cutting.busy)
	assert_almost_eq(cutting.progress, 0.5, 0.001)
	assert_eq(cutting.queue_count, 1)


func test_finished_pile_counts_after_item_arrives() -> void:
	_session.production.release(&"chair")
	for i in _session.data.products[&"chair"].total_minutes():
		_session.tick_minute()
	assert_eq(_panel.get_node("%FinishedValue").text, "1")
	await wait_seconds(1.5)
	assert_eq(_workshop.finished_pile.count, 1)


func test_finished_pile_placed_at_output_cell() -> void:
	var expected := _workshop.grid.cell_to_world(_session.data.layout.output_cell)
	assert_eq(_workshop.finished_pile.position, expected)
