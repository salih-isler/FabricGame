class_name ProductionJob
extends RefCounted
## Üretimdeki tek bir ürün: hangi üründen, reçetenin kaçıncı adımında.

var id: int
var product: ProductDef
var step_index: int = 0
var defects: Array[ProductDefect] = []
## Çalışan taşırken: ürünün götürüldüğü makine (son adımda boş; depoya ya da hurdaya gider).
var target_station: StringName = &""


func _init(p_id: int, p_product: ProductDef) -> void:
	id = p_id
	product = p_product


func current_step() -> ProductStep:
	return product.steps[step_index]


## Mevcut adımın istasyon türü (hangi makinede yapılacağı üretim sistemince seçilir).
func current_station_type() -> StringName:
	return current_step().station_id


## Mevcut adımdan sonraki istasyon türü (son adımda çağrılmaz).
func next_station_type() -> StringName:
	return product.steps[step_index + 1].station_id


func is_defective() -> bool:
	return not defects.is_empty()


func is_last_step() -> bool:
	return step_index >= product.steps.size() - 1
