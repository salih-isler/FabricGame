class_name ManagerState
extends RefCounted
## İşe alınmış bir yönetici: aday tanımı, sınıfı, maaşı, söz verilen yan hakları ve
## ortaya çıkmış gizli huyları.

## Gizli huylar bu kadar gün çalıştıktan sonra ortaya çıkar.
const TRAIT_REVEAL_DAYS := 3

var candidate: CandidateDef
var class_def: ManagerClassDef
var wage: int
var perks: Array[StringName] = []
var hired_day: int
var days_worked: int = 0


func _init(p_candidate: CandidateDef, p_class: ManagerClassDef, p_wage: int, p_day: int) -> void:
	candidate = p_candidate
	class_def = p_class
	wage = p_wage
	hired_day = p_day


func id() -> StringName:
	return candidate.id


func traits_revealed() -> bool:
	return days_worked >= TRAIT_REVEAL_DAYS


func has_trait(trait_name: String) -> bool:
	return trait_name in candidate.hidden_traits


## Etkinin gücü: 1 + (çarpan - 1) × adayın gücü.
func scaled(multiplier: float) -> float:
	return 1.0 + (multiplier - 1.0) * candidate.manager_strength
