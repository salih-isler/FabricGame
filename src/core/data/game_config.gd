class_name GameConfig
extends RefCounted
## Genel oyun ayarları (data/config/game.json).

var work_start: int
var work_end: int
var seconds_per_game_minute: float
var workshop_size: Vector2i
## Dikkati 0 olan işçinin bir adımda hata yapma olasılığı. Dikkat arttıkça doğrusal azalır.
var defect_base_chance: float
## "fixes_others_defects" özellikli işçinin gelen bir hatayı düzeltme olasılığı.
var defect_fix_chance: float
## Oyun başındaki kasa (₺).
var starting_money: int
## Malzeme alırken kasanın inebileceği en düşük değer: -credit_limit (₺).
var credit_limit: int
## Borç taksitleri: gün → tutar. Günün sonunda ödenemezse oyun biter.
var debt_installments: Dictionary[int, int] = {}


static func from_dict(data: Dictionary, reader: DataReader) -> GameConfig:
	var config := GameConfig.new()
	config.work_start = reader.read_clock(data, "work_start")
	config.work_end = reader.read_clock(data, "work_end")
	config.seconds_per_game_minute = reader.read_float(data, "seconds_per_game_minute", 0.01, 10.0)
	config.workshop_size = reader.read_vector2i(data, "workshop_size", 4, 64)
	config.defect_base_chance = reader.read_float(data, "defect_base_chance", 0.0, 1.0)
	config.defect_fix_chance = reader.read_float(data, "defect_fix_chance", 0.0, 1.0)
	config.starting_money = reader.read_int(data, "starting_money", 0, 100000000)
	config.credit_limit = reader.read_int(data, "credit_limit", 0, 100000000)
	for raw in reader.read_array(data, "debt_installments", true):
		if not raw is Dictionary:
			reader.add_error("'debt_installments' içindeki her öğe nesne olmalı")
			continue
		var day := reader.read_int(raw, "day", 1, 1000)
		config.debt_installments[day] = reader.read_int(raw, "amount", 0, 100000000)
	if config.work_start >= config.work_end:
		reader.add_error("'work_start' 'work_end'den önce olmalı")
	return config
