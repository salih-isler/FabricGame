class_name StationDef
extends RefCounted
## Bir üretim istasyonunun tanımı (data/stations/*.json).

var id: StringName
var display_name: String
var color: Color
var defects: Array[String] = []


static func from_dict(data: Dictionary, reader: DataReader) -> StationDef:
	var station := StationDef.new()
	station.id = StringName(reader.read_string(data, "id"))
	station.display_name = reader.read_string(data, "name")
	station.color = reader.read_color(data, "color")
	station.defects = reader.read_string_array(data, "defects", false)
	return station
