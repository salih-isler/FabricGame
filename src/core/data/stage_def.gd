class_name StageDef
extends RefCounted
## Bir büyüme aşaması (config "stages"): Atölye, İmalathane, Fabrika, Büyük fabrika, Marka.
## Her aşama atölyeyi büyütür ve yeni makineleri, eklentileri, yöneticileri ve pazarları açar.

var stage: int
var display_name: String
var size: Vector2i
## Bu aşamaya geçiş bedeli (ilk aşama için 0).
var price: int
## Aşamayla birlikte gelen yeni dert (tasarım belgesindeki "Yeni dert" sütunu).
var description: String


static func from_dict(data: Dictionary, reader: DataReader) -> StageDef:
	var item := StageDef.new()
	item.stage = reader.read_int(data, "stage", 1, 10)
	item.display_name = reader.read_string(data, "name")
	item.size = reader.read_vector2i(data, "size", 4, 64)
	item.price = reader.read_int(data, "price", 0, 100000000)
	item.description = reader.read_optional_string(data, "description", "")
	return item
