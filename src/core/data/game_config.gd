class_name GameConfig
extends RefCounted
## Genel oyun ayarları (data/config/game.json).

var work_start: int
var work_end: int
var seconds_per_game_minute: float
var workshop_size: Vector2i


static func from_dict(data: Dictionary, reader: DataReader) -> GameConfig:
	var config := GameConfig.new()
	config.work_start = reader.read_clock(data, "work_start")
	config.work_end = reader.read_clock(data, "work_end")
	config.seconds_per_game_minute = reader.read_float(data, "seconds_per_game_minute", 0.01, 10.0)
	config.workshop_size = reader.read_vector2i(data, "workshop_size", 4, 64)
	if config.work_start >= config.work_end:
		reader.add_error("'work_start' 'work_end'den önce olmalı")
	return config
