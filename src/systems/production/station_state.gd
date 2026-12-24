class_name StationState
extends RefCounted
## Bir istasyonun anlık durumu: bekleyen işler, üzerinde çalışılan iş ve ilerlemesi.

var id: StringName
var queue: Array[ProductionJob] = []
var current: ProductionJob
## Mevcut işte tamamlanan dakika (işçi hızına göre kesirli olabilir).
var progress: float = 0.0
## Gün boyunca çalışarak geçen dakika; verim ve darboğaz raporu için.
var busy_minutes: int = 0
## Arızalıysa kalan iş dakikası; bu sürede istasyon çalışmaz.
var downtime_left: int = 0


func _init(p_id: StringName) -> void:
	id = p_id


func is_broken() -> bool:
	return downtime_left > 0


func is_busy() -> bool:
	return current != null


## Mevcut işin tamamlanma oranı, 0 ile 1 arası. Boştaysa 0.
func progress_ratio() -> float:
	if current == null:
		return 0.0
	return clampf(progress / float(current.current_step().minutes), 0.0, 1.0)
