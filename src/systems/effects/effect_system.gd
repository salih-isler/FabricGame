class_name EffectSystem
extends RefCounted
## Etkin güçlendirme ve zayıflatmalar (görev 2.6). Aynı kimlikli etki yeniden eklenirse
## süresi yenilenir. Gün sonunda süreler azalır, dolanlar kalkar.

signal effects_changed

var effects: Array[ActiveEffect] = []


func add(effect: ActiveEffect) -> void:
	for existing in effects:
		if existing.id == effect.id:
			effects.erase(existing)
			break
	effects.append(effect.duplicate_effect())
	effects_changed.emit()


func has_effect(effect_id: StringName) -> bool:
	for effect in effects:
		if effect.id == effect_id:
			return true
	return false


func speed_factor(worker_id: StringName) -> float:
	var factor := 1.0
	for effect in effects:
		if effect.applies_to(worker_id):
			factor *= effect.speed_multiplier
	return factor


func defect_factor(worker_id: StringName) -> float:
	var factor := 1.0
	for effect in effects:
		if effect.applies_to(worker_id):
			factor *= effect.defect_multiplier
	return factor


func fatigue_factor(worker_id: StringName) -> float:
	var factor := 1.0
	for effect in effects:
		if effect.applies_to(worker_id):
			factor *= effect.fatigue_multiplier
	return factor


func morale_change(worker_id: StringName) -> float:
	var total := 0.0
	for effect in effects:
		if effect.applies_to(worker_id):
			total += effect.morale_per_day
	return total


func remove(effect_id: StringName) -> void:
	for effect in effects.duplicate():
		if effect.id == effect_id:
			effects.erase(effect)
			effects_changed.emit()


## Gün sonu: süreleri bir azaltır, dolanları kaldırır. Süresi negatif olanlar kalıcıdır
## (yönetici etkileri gibi) ve ancak remove() ile kalkar.
func end_day() -> void:
	var changed := false
	for effect in effects.duplicate():
		if effect.days_left < 0:
			continue
		effect.days_left -= 1
		if effect.days_left <= 0:
			effects.erase(effect)
		changed = true
	if changed:
		effects_changed.emit()
