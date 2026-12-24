class_name ProductDefect
extends RefCounted
## Üründe bir istasyonda oluşan hata: nerede ve ne tür (örnek: "Sallanan ayak").

var station_id: StringName
var description: String
## Hatayı yapan işçi; gözlem ve hikaye için (görev 2.1, 2.5).
var worker_id: StringName


func _init(p_station_id: StringName, p_description: String, p_worker_id: StringName) -> void:
	station_id = p_station_id
	description = p_description
	worker_id = p_worker_id
