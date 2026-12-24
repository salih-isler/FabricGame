class_name WorkerState
extends RefCounted
## Bir işçinin oyun içindeki anlık durumu. Tanım (WorkerDef) değişmez; bu sınıf değişir.

var definition: WorkerDef
## Atandığı istasyon; boştaysa &"".
var station_id: StringName = &""


func _init(p_definition: WorkerDef) -> void:
	definition = p_definition


func id() -> StringName:
	return definition.id


func is_assigned() -> bool:
	return station_id != &""
