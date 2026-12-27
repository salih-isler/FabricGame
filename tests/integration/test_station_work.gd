extends GutTest
## Tezgahta işlenen parçanın ve çalışan hareketinin üretimle uyumunu doğrular.

const WORKSHOP_SCENE := preload("res://src/world/workshop/workshop.tscn")

var _session: GameSession
var _workshop: Workshop


func before_each() -> void:
	_session = GameSession.new(1, GameData.load_from(GameData.DEFAULT_ROOT))
	_workshop = WORKSHOP_SCENE.instantiate()
	add_child_autofree(_workshop)
	_workshop.setup(_session.data)
	_workshop.bind_production(_session.production)
	_workshop.bind_workers(_session.workers)
	_workshop.bind_time(_session.time)


func _start_cutting() -> Station:
	_session.workers.assign(&"emre", &"cutting")
	_session.time.start_workday()
	_session.production.release(&"chair")
	for i in 5:
		_session.tick_minute()
	return _workshop.stations[&"cutting"]


func test_every_machine_has_art_and_motions() -> void:
	for station_id in _session.data.stations:
		var visual := _session.data.stations[station_id].visual
		assert_true(StationWork.STANDS.has(visual), "%s: duruş yeri yok" % visual)
		assert_true(visual in Worker.WORK_ROWS, "%s: çalışma karesi yok" % visual)


func test_every_product_can_be_painted_on_turntable() -> void:
	for product_id in _session.data.products:
		var sheet := ProductShapes.sprite_name(product_id).replace("product_", "turn_")
		assert_true(SpriteManifest.OFFSETS.has(sheet), "%s görseli yok" % sheet)


func test_layout_is_not_a_straight_line() -> void:
	var columns := {}
	var rows := {}
	for cell in _session.data.layout.station_cells.values():
		columns[cell.x] = true
		rows[cell.y] = true
	assert_gt(columns.size(), 1)
	assert_gt(rows.size(), 1)


func test_station_runs_only_with_worker_and_clock() -> void:
	var cutting := _start_cutting()
	assert_true(cutting.running)
	assert_true(cutting.work.busy)
	_session.time.set_speed(0)
	assert_false(cutting.running, "Duraklatınca bıçak durur")
	assert_true(_workshop.workers[&"emre"].frozen, "Duraklatınca hareket donar")
	_session.time.set_speed(1)
	assert_true(cutting.running)
	assert_false(_workshop.workers[&"emre"].frozen)
	_session.workers.assign(&"emre", &"sanding")
	assert_false(cutting.running, "Başında kimse yokken çalışmaz")


func test_paused_station_does_not_advance() -> void:
	var cutting := _start_cutting()
	_session.time.set_speed(0)
	await wait_physics_frames(2)
	var time_before := cutting.work.time
	var shown_before := cutting.work.progress
	await wait_physics_frames(5)
	assert_eq(cutting.work.time, time_before)
	assert_eq(cutting.work.progress, shown_before)


func test_board_position_follows_progress() -> void:
	var work := StationWork.new()
	work.visual = &"saw"
	work.progress = 0.25
	assert_almost_eq(work.phase(), 0.25, 0.001, "İşsiz tezgahta tek geçiş")
	work.progress = 1.0
	assert_eq(work.phase(), 1.0, "İş bitince parça çıkmıştır")


func test_long_cut_is_split_into_passes() -> void:
	_session.production.release(&"chair")
	var job := _session.production.stations[&"cutting"].current
	if job == null:
		job = _session.production.stations[&"cutting"].queue[0]
	var work := StationWork.new()
	work.visual = &"saw"
	work.set_job(job, StationWork.PASS_SECONDS * 4.0)
	work.progress = 0.25
	assert_almost_eq(work.phase(), 0.0, 0.001, "İkinci parça yeni kondu")
	work.progress = 0.375
	assert_almost_eq(work.phase(), 0.5, 0.001)


func test_frames_stay_inside_sheet() -> void:
	var work := StationWork.new()
	for visual in Worker.WORK_ROWS:
		work.visual = visual
		for i in 200:
			work.progress = i / 199.0
			work.time = i * 0.173
			assert_between(work.frame(), 0, Worker.WORK_COLUMNS - 1)
