class_name ManagerClassDef
extends RefCounted
## Yönetici sınıfı (data/manager_classes/*.json): fabrikaya ve işçilere etkisi.
## Çarpanlar adayın gücüyle ölçeklenir: etki = 1 + (çarpan - 1) × güç.

var id: StringName
var display_name: String
var description: String
var speed: float = 1.0
var defect: float = 1.0
var fatigue: float = 1.0
var morale_per_day: float = 0.0
## Satış müdürü: günlük ek teklif.
var extra_offers: int = 0
## Vardiya şefi: iş günü bu kadar dakika uzar.
var work_minutes_bonus: int = 0
## Ustabaşı: işçileri izlemenin verdiği bilgi çarpanı (rapor).
var observation: float = 1.0


static func from_dict(data: Dictionary, reader: DataReader) -> ManagerClassDef:
	var item := ManagerClassDef.new()
	item.id = StringName(reader.read_string(data, "id"))
	item.display_name = reader.read_string(data, "name")
	item.description = reader.read_string(data, "description")
	var effects := reader.read_dict(data, "effects")
	if effects.has("speed"):
		item.speed = reader.read_float(effects, "speed", 0.1, 3.0)
	if effects.has("defect"):
		item.defect = reader.read_float(effects, "defect", 0.1, 3.0)
	if effects.has("fatigue"):
		item.fatigue = reader.read_float(effects, "fatigue", 0.1, 3.0)
	if effects.has("morale_per_day"):
		item.morale_per_day = reader.read_float(effects, "morale_per_day", -20.0, 20.0)
	if effects.has("extra_offers"):
		item.extra_offers = reader.read_int(effects, "extra_offers", 0, 10)
	if effects.has("work_minutes_bonus"):
		item.work_minutes_bonus = reader.read_int(effects, "work_minutes_bonus", 0, 360)
	if effects.has("observation"):
		item.observation = reader.read_float(effects, "observation", 1.0, 5.0)
	return item
