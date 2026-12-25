class_name TransportTask
extends RefCounted
## Bir işçinin taşıma görevi: ürünü almaya gider, hedefe götürür, yerine döner.

enum Leg { TO_PICKUP, TO_TARGET, RETURN }

var worker_id: StringName
var job: ProductionJob
var from_station: StringName
var leg := Leg.TO_PICKUP
## Bu ayağın bitmesine kalan oyun dakikası.
var minutes_left := 0


func _init(p_worker_id: StringName, p_job: ProductionJob, p_from: StringName) -> void:
	worker_id = p_worker_id
	job = p_job
	from_station = p_from
