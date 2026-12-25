extends GutTest
## Makine deposu: satın alınan makine önce depoya girer (parası ödenir), sonra hücreye kurulur.

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_session = GameSession.new(4, _data)
	_session.economy.money = 100000


func test_purchase_goes_to_inventory_and_charges() -> void:
	var price := _data.stations[&"assembly"].price
	assert_true(_session.purchase_machine(&"assembly"))
	assert_eq(_session.economy.money, 100000 - price)
	assert_eq(_session.facility.inventory, [&"assembly"] as Array[StringName])
	assert_eq(_session.facility.count_of(&"assembly"), 1, "Henüz atölyede değil")


func test_cannot_buy_locked_or_unaffordable() -> void:
	assert_false(_session.purchase_machine(&"cnc"), "4. aşama makinesi")
	_session.economy.money = 0
	assert_false(_session.purchase_machine(&"assembly"))
	assert_true(_session.facility.inventory.is_empty())


func test_place_from_inventory() -> void:
	_session.purchase_machine(&"assembly")
	var cell := _session.facility.free_cells()[0]
	var placement := _session.place_from_inventory(&"assembly", cell)
	assert_not_null(placement)
	assert_true(_session.facility.inventory.is_empty())
	assert_eq(_session.facility.count_of(&"assembly"), 2)
	assert_true(_session.production.stations.has(placement.instance_id))


func test_occupied_cell_keeps_machine_in_inventory() -> void:
	_session.purchase_machine(&"assembly")
	var occupied := _data.layout.station_cells[&"cutting"]
	assert_null(_session.place_from_inventory(&"assembly", occupied))
	assert_eq(_session.facility.inventory.size(), 1)


func test_cannot_place_what_is_not_owned() -> void:
	assert_null(_session.place_from_inventory(&"assembly", _session.facility.free_cells()[0]))


func test_inventory_is_saved() -> void:
	_session.purchase_machine(&"sanding")
	var restored := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(_session))), _data
	)
	assert_eq(restored.facility.inventory, [&"sanding"] as Array[StringName])
