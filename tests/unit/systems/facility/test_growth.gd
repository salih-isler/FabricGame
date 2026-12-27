extends GutTest
## Büyüme (Aşama 3): makine alma ve yerleştirme, ikinci hat, yeni ürünler, depo, teslimat,
## atölyeyi genişletme.
const EARLY_CALENDAR := preload("res://tests/fixtures/early_calendar.gd")

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = EARLY_CALENDAR.load_data()
	_data.config.defect_base_chance = 0.0
	_data.config.fatigue_per_minute = 0.0
	_session = GameSession.new(9, _data)
	_session.choose(0)
	_session.economy.money = 1000000


func _free_cell() -> Vector2i:
	return _session.facility.free_cells()[0]


func test_real_data_valid_with_growth_content() -> void:
	assert_eq(_data.errors, [] as Array[String], "\n".join(_data.errors))
	assert_eq(_data.config.stages.size(), 5)
	assert_has(_data.stations, &"cnc")
	assert_has(_data.products, &"sofa")


func test_buy_machine_places_and_charges() -> void:
	var cell := _free_cell()
	var before := _session.economy.money
	var placement := _session.buy_machine(&"assembly", cell)
	assert_not_null(placement)
	assert_eq(placement.instance_id, &"assembly_2")
	assert_eq(_session.economy.money, before - _data.stations[&"assembly"].price)
	assert_has(_session.production.stations, &"assembly_2")
	assert_eq(_session.production.stations[&"assembly_2"].type_id, &"assembly")
	assert_does_not_have(_session.facility.free_cells(), cell)


func test_cannot_place_on_occupied_cell() -> void:
	var cutting_cell: Vector2i = _data.layout.station_cells[&"cutting"]
	assert_eq(_session.machine_problem(&"assembly", cutting_cell), "Hücre dolu")
	assert_null(_session.buy_machine(&"assembly", cutting_cell))
	assert_eq(_session.machine_problem(&"assembly", _data.layout.output_cell), "Hücre dolu")


func test_locked_machine_needs_stage() -> void:
	assert_ne(_session.machine_problem(&"cnc", _free_cell()), "")
	assert_null(_session.buy_machine(&"cnc", _free_cell()))


func test_cannot_buy_without_money() -> void:
	_session.economy.money = 100
	assert_eq(_session.machine_problem(&"assembly", _free_cell()), "Kasada yeterli para yok")


func test_new_machine_unlocks_products() -> void:
	assert_false(_session.production.can_produce(&"shelf"))
	_session.advance_stage()
	_session.buy_machine(&"panel_saw", _free_cell())
	assert_true(_session.production.can_produce(&"shelf"))
	assert_true(_session.production.can_produce(&"coffee_table"))


func test_second_line_shares_work() -> void:
	_session.buy_machine(&"assembly", _free_cell())
	for i in 4:
		_session.production.release(&"chair")
	# Montaja gelen işler iki makineye dağılmalı: elle montaj kuyruklarına koy.
	var job_a := ProductionJob.new(900, _data.products[&"chair"])
	var job_b := ProductionJob.new(901, _data.products[&"chair"])
	job_a.step_index = 2
	job_b.step_index = 2
	_session.production._enqueue(job_a)
	_session.production._enqueue(job_b)
	var loads := [
		_session.production.load_of(&"assembly"), _session.production.load_of(&"assembly_2")
	]
	assert_eq(loads, [1, 1])


func test_second_line_increases_throughput() -> void:
	var one_line := _chairs_in_a_day(false)
	var two_lines := _chairs_in_a_day(true)
	assert_gt(two_lines, one_line, "İkinci montaj tezgahı darboğazı açar")


func _chairs_in_a_day(second_line: bool) -> int:
	# İşçiden bağımsız (her makine reçete hızında): montaj (45 dk) darboğazdır.
	var data := GameData.load_from(GameData.DEFAULT_ROOT)
	# Depodaki ürün sayılıyor: taşıyıcı mağazaya götürmesin.
	data.config.retail_shelf_capacity = 0
	var session := GameSession.new(1, data)
	session.choose(0)
	session.economy.money = 1000000
	session.production.workers = null
	if second_line:
		session.buy_machine(&"assembly", session.facility.free_cells()[0])
	session.start_day()
	for i in 30:
		session.production.release(&"chair")
	while session.time.phase == TimeSystem.Phase.WORKDAY:
		session.tick_minute()
	return session.production.finished.size()


func test_storage_full_blocks_last_station() -> void:
	_session.production.workers = null
	_session.production.storage_capacity = 1
	_session.production.finished.append(ProductionJob.new(500, _data.products[&"chair"]))
	_session.production.release(&"chair")
	for i in 200:
		_session.production.tick_minute()
	var painting := _session.production.stations[&"painting"]
	assert_true(painting.blocked, "Depo dolu: boya tezgahı bekler")
	assert_eq(_session.production.finished.size(), 1)
	_session.production.take_finished(&"chair", 1)
	assert_false(painting.blocked)
	assert_eq(_session.production.finished.size(), 1, "Bekleyen ürün depoya girdi")


func test_storage_upgrade_raises_capacity() -> void:
	var before := _session.production.storage_capacity
	_session.advance_stage()
	_session.time.day = 5
	assert_true(_session.buy_upgrade(&"warehouse"))
	assert_eq(_session.production.storage_capacity, before + _data.upgrades[&"warehouse"].storage)


func test_delivery_capacity_limits_day_end() -> void:
	_session.delivery_capacity = 2
	_session.economy.accept(&"day1_kose_kafe")
	for i in 4:
		_session.production.finished.append(ProductionJob.new(600 + i, _data.products[&"chair"]))
	_session.start_day()
	while _session.time.phase == TimeSystem.Phase.WORKDAY:
		_session.tick_minute()
	assert_eq(_session.economy.accepted[0].delivered, 2)
	assert_eq(_session.production.finished_count(&"chair"), 2, "Kalanlar stokta bekler")


func test_advance_stage_grows_workshop() -> void:
	var size_before := _session.facility.grid_size
	watch_signals(_session.facility)
	assert_true(_session.advance_stage())
	assert_eq(_session.facility.stage, 2)
	assert_gt(_session.facility.grid_size.x, size_before.x)
	assert_signal_emitted(_session.facility, "expanded")
	assert_true(_session.facility.is_unlocked(&"panel_saw"))


func test_stage_costs_money() -> void:
	_session.economy.money = 100
	assert_false(_session.advance_stage())
	assert_eq(_session.facility.stage, 1)


func test_upgrade_needs_stage() -> void:
	_session.time.day = 10
	assert_false(_session.can_buy_upgrade(&"warehouse"), "Depo 2. aşamada")


func test_facility_survives_save() -> void:
	_session.advance_stage()
	var placement := _session.buy_machine(&"panel_saw", _free_cell())
	var loaded := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(_session))), _data
	)
	assert_eq(loaded.facility.stage, 2)
	assert_eq(loaded.facility.grid_size, _session.facility.grid_size)
	assert_not_null(loaded.facility.placement(placement.instance_id))
	assert_has(loaded.production.stations, placement.instance_id)
	assert_true(loaded.production.can_produce(&"shelf"))
