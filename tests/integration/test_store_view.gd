extends GutTest
## Mağaza görüntüsü: raflar stoğu gösterir, satışta müşteri gelir, taşıyıcı koliyle yürür,
## mağaza kamera sınırına dahildir.

const WORKSHOP_SCENE := preload("res://src/world/workshop/workshop.tscn")

var _session: GameSession
var _workshop: Workshop


func before_each() -> void:
	_session = GameSession.new(2, GameData.load_from(GameData.DEFAULT_ROOT))
	_workshop = WORKSHOP_SCENE.instantiate()
	add_child_autofree(_workshop)
	_workshop.setup(_session.data)
	_workshop.bind_production(_session.production)
	_workshop.bind_retail(_session.retail, 1)


func test_store_is_inside_world_rect() -> void:
	var store := _workshop.store()
	assert_true(_workshop.get_world_rect().encloses(store.world_rect()))
	assert_gt(store.cell(store.origin).x, _workshop.grid.world_rect().get_center().x)


func test_shelves_show_stock() -> void:
	var store := _workshop.store()
	assert_eq(store.shelves.size(), StoreArea.SLOT_COUNT)
	assert_eq(store.shelves[0].product_id, &"chair")
	_session.retail.shelf[&"chair"] = 3
	_session.retail.shelf_changed.emit()
	assert_eq(store.shelves[0].count, 3)


func test_sale_brings_a_customer() -> void:
	var store := _workshop.store()
	_session.retail.customer_served.emit(&"chair", 1500)
	assert_eq(store.customers.size(), 1)
	_session.retail.customer_missed.emit(&"table")
	assert_eq(store.customers.size(), 2)


func test_carrier_carries_box() -> void:
	var store := _workshop.store()
	assert_false(store.carrier.carrying)
	var load: Array[StringName] = [&"chair"]
	_session.retail.carrier_departed.emit(load)
	assert_true(store.carrier.carrying)
	assert_true(store.carrier.is_moving())
	_session.retail.carrier_delivered.emit(load)
	assert_false(store.carrier.carrying)


func test_customer_completes_visit_and_leaves() -> void:
	var store := _workshop.store()
	_session.retail.customer_served.emit(&"chair", 1500)
	# Ziyaret gerçek zamanlıdır: kapı → raf → kasa → sokak (yaklaşık 9 sn).
	await wait_until(func() -> bool: return store.customers.is_empty(), 15.0)
	assert_true(store.customers.is_empty(), "Müşteri alışverişi bitirip çıkar")


func test_truck_docks_loads_and_leaves() -> void:
	var truck := _workshop.truck
	assert_false(truck.visible, "Gün içinde kamyon yok")
	truck.arrive()
	await wait_until(func() -> bool: return truck.is_docked, 5.0)
	assert_true(truck.is_docked)
	assert_almost_eq(truck.position.distance_to(truck.dock_point), 0.0, 1.0)
	var report := DayReport.new()
	var order := _session.data.orders[&"day1_kose_kafe"]
	report.deliveries.append(DayReport.Delivery.new(order, 2, 2400))
	_workshop.ship(report)
	await wait_until(func() -> bool: return not truck.visible, 8.0)
	assert_false(truck.visible, "Yüklenen kamyon gider")


func test_buildings_are_enclosed_with_doors() -> void:
	var grid := _workshop.grid
	# Fabrika: ön iki duvar; rampa ve mağazaya bakan yan kapı boş.
	var dock := WorkshopWalls.DOCK_WIDTH
	var apron := WorkshopWalls.APRON
	assert_eq(_workshop.front_walls.size(), grid.size.x - dock + grid.size.y - 1 + apron * 2)
	# Mağaza kapalı bina; satış önündeki meydanda (raflar ve kasa binanın önünde).
	var store := _workshop.store()
	for shelf in store.shelves:
		assert_gt(grid.world_to_cell(shelf.position).y, store.origin.y + StoreArea.SIZE.y - 1)


func test_outside_world_surrounds_buildings() -> void:
	var bounds := _workshop.get_bounds_rect()
	assert_true(bounds.encloses(_workshop.get_world_rect()), "Dünya binaları kapsar")
	assert_gt(bounds.get_area(), _workshop.get_world_rect().get_area() * 2.0)


func test_carrier_walks_through_factory_door() -> void:
	var store := _workshop.store()
	var load: Array[StringName] = [&"chair"]
	_session.retail.carrier_departed.emit(load)
	assert_ne(store.factory_door_inside, Vector2.ZERO)
	var door_cell := _workshop.grid.world_to_cell(store.factory_door_outside)
	assert_eq(door_cell.x, _workshop.grid.size.x, "Kapının dışı fabrikanın hemen yanında")


func test_salesperson_appears_at_counter() -> void:
	var store := _workshop.store()
	assert_false(store.seller.visible)
	_session.time.day = _session.data.config.retail_salesperson_unlock_day
	_session.hire_salesperson()
	assert_true(store.seller.visible)
	assert_lt(store.seller.position.distance_to(store.counter.position), 40.0)
