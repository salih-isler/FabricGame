class_name MachinePlacement
extends RefCounted
## Atölyeye yerleştirilmiş bir makine: kendi kimliği (ör. "assembly_2"), türü (istasyon
## tanımı, ör. "assembly") ve hücresi.

var instance_id: StringName
var type_id: StringName
var cell: Vector2i


func _init(p_instance_id: StringName, p_type_id: StringName, p_cell: Vector2i) -> void:
	instance_id = p_instance_id
	type_id = p_type_id
	cell = p_cell
