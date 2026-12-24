extends GutTest
## Ayarlar (user://settings.cfg yerine geçici dosya) ve ses yöneticisi (görev 5.3, 5.4).

const TEST_PATH := "user://test_settings.cfg"


func after_each() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)


func test_settings_round_trip() -> void:
	var settings := GameSettings.new()
	settings.path = TEST_PATH
	settings.set_volumes(0.3, 1.5, -1.0)
	settings.set_tutorial_done(true)
	settings.save_to_disk()
	var loaded := GameSettings.new()
	loaded.path = TEST_PATH
	loaded.load_from_disk()
	assert_almost_eq(loaded.master_volume, 0.3, 0.001)
	assert_almost_eq(loaded.music_volume, 1.0, 0.001, "1'e kırpılır")
	assert_almost_eq(loaded.sfx_volume, 0.0, 0.001, "0'a kırpılır")
	assert_true(loaded.tutorial_done)


func test_missing_settings_file_keeps_defaults() -> void:
	var settings := GameSettings.new()
	settings.path = "user://yok_boyle_dosya.cfg"
	settings.load_from_disk()
	assert_false(settings.tutorial_done)
	assert_almost_eq(settings.master_volume, 0.9, 0.001)


func test_all_sounds_exist() -> void:
	for sfx_name in AudioManager.SFX_NAMES:
		assert_true(
			ResourceLoader.exists(AudioManager.SFX_DIR + sfx_name + ".wav"), sfx_name + " eksik"
		)
	assert_true(ResourceLoader.exists(AudioManager.MUSIC_PATH))


func test_audio_manager_buses_and_volume() -> void:
	var audio: AudioManager = Game.audio
	assert_not_null(audio)
	assert_true(AudioServer.get_bus_index(AudioManager.BUS_MUSIC) >= 0)
	assert_true(AudioServer.get_bus_index(AudioManager.BUS_SFX) >= 0)
	var settings := GameSettings.new()
	settings.set_volumes(1.0, 0.0, 0.5)
	audio.apply_settings(settings)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioManager.BUS_MUSIC)))
	var sfx_db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioManager.BUS_SFX))
	assert_almost_eq(sfx_db, linear_to_db(0.5), 0.01)
	audio.apply_settings(Game.settings)


func test_unknown_sound_is_ignored() -> void:
	Game.audio.play("boyle_ses_yok")
	assert_false(Game.audio.has_sound("boyle_ses_yok"))
	assert_true(Game.audio.has_sound("click"))
