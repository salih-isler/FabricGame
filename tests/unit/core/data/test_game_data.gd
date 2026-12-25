extends GutTest
## Gerçek data/ klasörünün geçerli olduğunu ve yükleyicinin hataları yakaladığını doğrular.

const ALT_ROOT := "res://tests/fixtures/data_alt"
const INVALID_ROOT := "res://tests/fixtures/data_invalid"


func test_real_data_is_valid() -> void:
	var data := GameData.load_from(GameData.DEFAULT_ROOT)
	assert_eq(data.errors, [] as Array[String], "\n".join(data.errors))


func test_real_data_has_first_week_content() -> void:
	var data := GameData.load_from(GameData.DEFAULT_ROOT)
	assert_eq(data.workers.size(), 4, "İlk hafta 4 işçi")
	for station_id in [&"cutting", &"sanding", &"assembly", &"painting"]:
		assert_has(data.stations, station_id)
	assert_has(data.products, &"chair")


func test_real_chair_passes_all_four_stations() -> void:
	var chair: ProductDef = GameData.load_from(GameData.DEFAULT_ROOT).products[&"chair"]
	var station_ids: Array[StringName] = []
	for step in chair.steps:
		station_ids.append(step.station_id)
	assert_eq(station_ids, [&"cutting", &"sanding", &"assembly", &"painting"] as Array[StringName])


func test_worker_list_is_sorted_by_id() -> void:
	var ids: Array[StringName] = []
	for worker in GameData.load_from(GameData.DEFAULT_ROOT).worker_list():
		ids.append(worker.id)
	assert_eq(ids, [&"emre", &"fatma", &"hasan_usta", &"murat"] as Array[StringName])


func test_alternative_data_changes_values() -> void:
	var data := GameData.load_from(ALT_ROOT)
	assert_true(data.is_valid(), "\n".join(data.errors))
	assert_eq(data.config.work_start, 9 * 60)
	assert_eq(data.config.work_end, 17 * 60)
	assert_eq(data.config.workshop_size, Vector2i(8, 6))
	assert_eq(data.workers[&"ali"].stat(&"speed"), 50)
	assert_eq(data.products[&"stool"].total_minutes(), 20)


func test_session_uses_data_values() -> void:
	# "Dosyadaki değer değişince oyun da değişiyor" şartı.
	var session := GameSession.new(1, GameData.load_from(ALT_ROOT))
	assert_eq(session.time.work_start, 9 * 60)
	assert_eq(session.time.work_end, 17 * 60)
	assert_eq(session.time.minute_of_day, 9 * 60)


func test_invalid_data_reports_every_problem() -> void:
	var data := GameData.load_from(INVALID_ROOT)
	assert_false(data.is_valid())
	var all := "\n".join(data.errors)
	assert_string_contains(all, "'work_start' 'work_end'den önce olmalı")
	assert_string_contains(all, "'workshop_size' iki sayılık liste olmalı")
	assert_string_contains(all, "'speed' 0 ile 100 arasında olmalı")
	assert_string_contains(all, "'attention' tam sayı olmalı")
	assert_string_contains(all, "'teamwork' tam sayı olmalı")
	assert_string_contains(all, "dosya adıyla")
	assert_string_contains(all, "broken_json.json: satır")
	assert_string_contains(all, "geçerli bir renk değil")
	assert_string_contains(all, "'defects' boş olmayan liste olmalı")
	assert_string_contains(all, "bilinmeyen istasyon 'welding'")
	assert_string_contains(all, "workshop_layout: bilinmeyen istasyon 'welding'")
	assert_string_contains(all, "'cutting' istasyonu iki kez yerleştirilmiş")
	assert_string_contains(all, "atölye dışında")


func test_invalid_items_are_not_added() -> void:
	var data := GameData.load_from(INVALID_ROOT)
	assert_false(data.workers.has(&"bad_stats"))
	assert_false(data.workers.has(&"baska"))
	assert_false(data.stations.has(&"cutting"))


func test_real_layout_places_four_stations_inside_workshop() -> void:
	var data := GameData.load_from(GameData.DEFAULT_ROOT)
	assert_eq(data.layout.station_cells.size(), 4)
	var grid_rect := Rect2i(Vector2i.ZERO, data.config.workshop_size)
	for cell in data.layout.station_cells.values():
		assert_true(grid_rect.has_point(cell))


func test_intro_letter_loaded() -> void:
	var data := GameData.load_from(GameData.DEFAULT_ROOT)
	assert_false(data.intro_pages.is_empty())
	assert_ne(data.intro_greeting, "")
	assert_ne(data.intro_signature, "")
