class_name StationDef
extends RefCounted
## Bir üretim istasyonunun tanımı (data/stations/*.json).

var id: StringName
var display_name: String
var color: Color
var defects: Array[String] = []
## Geçici çizim türü: bench, saw, sander, assembly, paint_booth.
var visual: StringName
## Mağazadan bir tane daha almanın bedeli.
var price: int
## Satın alınabildiği en erken büyüme aşaması.
var stage: int


static func from_dict(data: Dictionary, reader: DataReader) -> StationDef:
	var station := StationDef.new()
	station.id = StringName(reader.read_string(data, "id"))
	station.display_name = reader.read_string(data, "name")
	station.color = reader.read_color(data, "color")
	station.defects = reader.read_string_array(data, "defects", false)
	station.visual = StringName(reader.read_optional_string(data, "visual", "bench"))
	station.price = reader.read_int(data, "price", 0, 100000000) if data.has("price") else 0
	station.stage = reader.read_int(data, "stage", 1, 10) if data.has("stage") else 1
	return station
