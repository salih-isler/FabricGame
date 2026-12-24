class_name PerkDef
extends RefCounted
## Yan hak (data/perks/*.json): günlük maliyeti ve verildiğinde moral katkısı.
## Söz verilip kaldırılırsa moral düşer, yönetici ayrılır (görev 4.3).

var id: StringName
var display_name: String
var daily_cost: int
var morale: int


static func from_dict(data: Dictionary, reader: DataReader) -> PerkDef:
	var item := PerkDef.new()
	item.id = StringName(reader.read_string(data, "id"))
	item.display_name = reader.read_string(data, "name")
	item.daily_cost = reader.read_int(data, "daily_cost", 0, 100000)
	item.morale = reader.read_int(data, "morale", -50, 50)
	return item
