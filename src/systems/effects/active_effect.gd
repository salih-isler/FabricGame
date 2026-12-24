class_name ActiveEffect
extends RefCounted
## Süreli bir güçlendirme ya da zayıflatma: hız, hata, yorgunluk çarpanları ve günlük moral.
## Hedef boşsa (&"") bütün işçilere uygulanır.

var id: StringName
var title: String
var target: StringName = &""
var days_left: int = 1
var speed_multiplier: float = 1.0
var defect_multiplier: float = 1.0
var fatigue_multiplier: float = 1.0
## Etki sürdükçe her gün sonunda morale eklenen miktar.
var morale_per_day: float = 0.0


func applies_to(worker_id: StringName) -> bool:
	return target == &"" or target == worker_id


static func from_dict(data: Dictionary, reader: DataReader) -> ActiveEffect:
	var effect := ActiveEffect.new()
	effect.id = StringName(reader.read_string(data, "id"))
	effect.title = reader.read_string(data, "title")
	var raw_target := reader.read_optional_string(data, "target", "all")
	effect.target = &"" if raw_target == "all" else StringName(raw_target)
	effect.days_left = reader.read_int(data, "days", -1, 30)
	if data.has("speed"):
		effect.speed_multiplier = reader.read_float(data, "speed", 0.0, 5.0)
	if data.has("defect"):
		effect.defect_multiplier = reader.read_float(data, "defect", 0.0, 5.0)
	if data.has("fatigue"):
		effect.fatigue_multiplier = reader.read_float(data, "fatigue", 0.0, 5.0)
	if data.has("morale_per_day"):
		effect.morale_per_day = reader.read_float(data, "morale_per_day", -100.0, 100.0)
	return effect


func duplicate_effect() -> ActiveEffect:
	var copy := ActiveEffect.new()
	copy.id = id
	copy.title = title
	copy.target = target
	copy.days_left = days_left
	copy.speed_multiplier = speed_multiplier
	copy.defect_multiplier = defect_multiplier
	copy.fatigue_multiplier = fatigue_multiplier
	copy.morale_per_day = morale_per_day
	return copy
