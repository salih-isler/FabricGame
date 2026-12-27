extends GutTest
## Tam ekran dünya haritası: pazar seçme, bilgi kartı ve fuara katılma.

const DIALOG := preload("res://src/ui/dialogs/world_map/world_map_dialog.tscn")

var _session: GameSession
var _dialog: WorldMapDialog
var _map: WorldMapView


func before_each() -> void:
	_session = GameSession.new(1, GameData.load_from(GameData.DEFAULT_ROOT))
	_dialog = DIALOG.instantiate()
	add_child_autofree(_dialog)
	_dialog.bind(_session)
	_dialog.open()
	_map = _dialog.get_node("%Map")
	await wait_physics_frames(3)


func test_map_fills_most_of_the_screen() -> void:
	var screen := _dialog.get_viewport_rect().size
	assert_eq(_dialog.size, screen)
	assert_gt(_map.map_rect().size.x, screen.x * 0.85)
	assert_almost_eq(_map.map_rect().size.aspect(), WorldMapData.shared().aspect, 0.01)


func test_tapping_a_market_shows_its_card() -> void:
	for market in _session.data.market_list():
		assert_eq(_map.market_at(_map.spot_of(market)), market.id)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = _map.spot_of(market)
		_map._gui_input(click)
		assert_eq((_dialog.get_node("%MarketName") as Label).text, market.display_name)
		assert_true(_dialog.tab(market.id).button_pressed)


func test_tapping_the_country_works_and_sea_does_not() -> void:
	var rect := _map.map_rect()
	var siberia := rect.position + Vector2(0.75, 0.18) * rect.size
	assert_eq(_map.market_at(siberia), &"russia")
	assert_eq(_map.market_at(rect.position + Vector2(0.35, 0.5) * rect.size), &"")


func test_join_fair_from_card() -> void:
	var button: Button = _dialog.get_node("%OpenButton")
	_dialog.select(&"middle_east")
	assert_true(button.disabled, "Aşama yetmiyor")
	_session.economy.money = 1000000
	while _session.facility.stage < 3:
		_session.advance_stage()
	assert_false(button.disabled)
	button.pressed.emit()
	assert_true(_session.economy.is_market_open(&"middle_east"))
	assert_true(button.disabled, "Açık pazar yeniden alınamaz")
