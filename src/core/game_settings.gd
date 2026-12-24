class_name GameSettings
extends RefCounted
## Oyuncu ayarları (user://settings.cfg): ses düzeyleri ve öğretici durumu.
## Oyun kaydından ayrıdır; yeni oyun başlatmak ayarları silmez.

signal changed

const DEFAULT_PATH := "user://settings.cfg"
const SECTION_AUDIO := "audio"
const SECTION_GAME := "game"

var master_volume := 0.9
var music_volume := 0.6
var sfx_volume := 0.8
var tutorial_done := false
var path := DEFAULT_PATH


func load_from_disk() -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	master_volume = clampf(
		float(config.get_value(SECTION_AUDIO, "master", master_volume)), 0.0, 1.0
	)
	music_volume = clampf(float(config.get_value(SECTION_AUDIO, "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value(SECTION_AUDIO, "sfx", sfx_volume)), 0.0, 1.0)
	tutorial_done = config.get_value(SECTION_GAME, "tutorial_done", false) == true


func save_to_disk() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION_AUDIO, "master", master_volume)
	config.set_value(SECTION_AUDIO, "music", music_volume)
	config.set_value(SECTION_AUDIO, "sfx", sfx_volume)
	config.set_value(SECTION_GAME, "tutorial_done", tutorial_done)
	config.save(path)


func set_volumes(master: float, music: float, sfx: float) -> void:
	master_volume = clampf(master, 0.0, 1.0)
	music_volume = clampf(music, 0.0, 1.0)
	sfx_volume = clampf(sfx, 0.0, 1.0)
	changed.emit()


func set_tutorial_done(value: bool) -> void:
	tutorial_done = value
	changed.emit()
