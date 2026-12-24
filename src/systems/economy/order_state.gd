class_name OrderState
extends RefCounted
## Kabul edilmiş bir siparişin durumu: kaç tanesi teslim edildi.

var definition: OrderDef
var delivered: int = 0


func _init(p_definition: OrderDef) -> void:
	definition = p_definition


func id() -> StringName:
	return definition.id


func remaining() -> int:
	return definition.quantity - delivered


func is_complete() -> bool:
	return remaining() <= 0
