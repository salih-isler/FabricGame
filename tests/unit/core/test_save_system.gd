extends GutTest
## Kayıt ve yükleme (görev 2.7): yüklenen oyun aynı durumda olmalı ve aynı şekilde sürmeli.

const TEST_PATH := "user://test_savegame.json"
const EARLY_CALENDAR := preload("res://tests/fixtures/early_calendar.gd")

var _data: GameData


func before_each() -> void:
	_data = EARLY_CALENDAR.load_data()
	# Bekleyen kartın kayda girdiği de denensin diye hikaye açık.
	_data.config.story_enabled = true
	SaveSystem.delete_save(TEST_PATH)


func after_each() -> void:
	SaveSystem.delete_save(TEST_PATH)


## Ortasında bir oyun: kartlar çözülmüş, işçiler atanmış, üretim kuyrukları dolu.
func _mid_game() -> GameSession:
	var session := GameSession.new(21, _data)
	session.choose(0)
	for offer in session.economy.offers.duplicate():
		session.economy.accept(offer.id)
	session.workers.assign(&"emre", &"cutting")
	session.workers.assign(&"fatma", &"sanding")
	session.workers.assign(&"hasan_usta", &"assembly")
	session.workers.assign(&"murat", &"painting")
	session.start_day()
	for i in 5:
		session.release_product(&"chair")
	session.release_product(&"table")
	for i in 170:
		session.tick_minute()
	var effect := ActiveEffect.new()
	effect.id = &"deneme"
	effect.title = "Deneme"
	effect.days_left = 2
	effect.speed_multiplier = 1.1
	session.effects.add(effect)
	session.story.set_flag(&"amca_reddedildi")
	return session


func test_round_trip_preserves_everything() -> void:
	var original := _mid_game()
	var before := SaveSystem.to_dict(original)
	var loaded := SaveSystem.from_dict(JSON.parse_string(JSON.stringify(before)), _data)
	assert_not_null(loaded)
	var after := SaveSystem.to_dict(loaded)
	assert_eq(JSON.stringify(after), JSON.stringify(before))


func test_loaded_game_continues_identically() -> void:
	# Aynı tohumdan aynı durum: kayıttan dönen oyun, hiç kaydedilmemiş olanla aynı sonucu verir.
	var original := _mid_game()
	var loaded := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(original))), _data
	)
	for session in [original, loaded]:
		while session.time.phase == TimeSystem.Phase.WORKDAY:
			session.tick_minute()
	assert_eq(loaded.economy.money, original.economy.money)
	assert_eq(loaded.production.rejected.size(), original.production.rejected.size())
	assert_eq(loaded.economy.completed.size(), original.economy.completed.size())
	assert_eq(loaded.knowledge.text(&"emre", &"speed"), original.knowledge.text(&"emre", &"speed"))


func test_save_and_load_file() -> void:
	var original := _mid_game()
	assert_true(SaveSystem.save(original, TEST_PATH))
	assert_true(SaveSystem.has_save(TEST_PATH))
	var loaded := SaveSystem.load_session(TEST_PATH, _data)
	assert_not_null(loaded)
	assert_eq(loaded.time.day, original.time.day)
	assert_eq(loaded.time.minute_of_day, original.time.minute_of_day)
	assert_eq(loaded.workers.workers[&"emre"].station_id, &"cutting")
	assert_true(loaded.story.has_flag(&"amca_reddedildi"))
	assert_true(loaded.effects.has_effect(&"deneme"))


func test_corrupt_save_returns_null() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("{ bozuk")
	file.close()
	assert_null(SaveSystem.load_session(TEST_PATH, _data))


func test_unknown_version_returns_null() -> void:
	var save := SaveSystem.to_dict(GameSession.new(1, _data))
	save["version"] = 999
	assert_null(SaveSystem.from_dict(save, _data))


func test_pending_story_card_survives_load() -> void:
	var session := GameSession.new(2, _data)
	var loaded := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(session))), _data
	)
	assert_true(loaded.story.has_pending())
	assert_eq(loaded.story.current().id, &"day1_morning_intro")


func test_large_rng_state_survives_json() -> void:
	# RNG durumu 64 bit; JSON sayısı yerine metin olarak saklanmalı.
	var session := GameSession.new(123456789, _data)
	var loaded := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(session))), _data
	)
	assert_eq(loaded.production.rng.state, session.production.rng.state)
	assert_eq(loaded.production.rng.randf(), session.production.rng.randf())
