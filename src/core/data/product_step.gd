class_name ProductStep
extends RefCounted
## Ürün reçetesindeki bir adım: hangi istasyonda, ortalama bir işçiyle kaç dakika.

var station_id: StringName
var minutes: int


static func from_dict(data: Dictionary, reader: DataReader) -> ProductStep:
	var step := ProductStep.new()
	step.station_id = StringName(reader.read_string(data, "station"))
	step.minutes = reader.read_int(data, "minutes", 1, 24 * 60)
	return step
