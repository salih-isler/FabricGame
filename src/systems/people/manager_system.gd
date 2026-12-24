class_name ManagerSystem
extends RefCounted
## Yöneticiler (görev 4.1). Her yönetici sınıfına göre kalıcı bir etki bırakır (hız, hata,
## yorgunluk, moral); gizli huyları da etkiye eklenir:
##   harsh (sert)          her gün herkesin morali biraz daha düşer
##   favoritism (kayırma)  herkesin morali azar azar düşer
##   scheming (iş çeviren) her gün kasadan küçük bir miktar kaybolur
##   overpromise           satış müdürü: ek teklifler, ama teslim süreleri kısa
##   stubborn (inatçı)     yeni makinelere direnir (hız etkisi yarım)

signal manager_hired(manager_id: StringName)
signal manager_left(manager_id: StringName, reason: String)
signal traits_revealed(manager_id: StringName)

const HARSH_MORALE_PER_DAY := -2.0
const FAVORITISM_MORALE_PER_DAY := -1.0
## İş çeviren yöneticinin her gün kasadan götürdüğü.
const SCHEMING_DAILY_LOSS := 300

var managers: Array[ManagerState] = []
var _effects: EffectSystem


func _init(effects: EffectSystem) -> void:
	_effects = effects


func hire(
	candidate: CandidateDef,
	class_def: ManagerClassDef,
	wage: int,
	day: int,
	perks: Array[StringName]
) -> ManagerState:
	var manager := ManagerState.new(candidate, class_def, wage, day)
	manager.perks = perks.duplicate()
	managers.append(manager)
	_effects.add(effect_for(manager))
	manager_hired.emit(manager.id())
	return manager


func remove(manager_id: StringName, reason: String) -> void:
	var manager := get_manager(manager_id)
	if manager == null:
		return
	managers.erase(manager)
	_effects.remove(effect_id(manager_id))
	manager_left.emit(manager_id, reason)


func get_manager(manager_id: StringName) -> ManagerState:
	for manager in managers:
		if manager.id() == manager_id:
			return manager
	return null


func count_of_class(class_id: StringName) -> int:
	var total := 0
	for manager in managers:
		if manager.class_def.id == class_id:
			total += 1
	return total


func extra_offers() -> int:
	var total := 0
	for manager in managers:
		total += manager.class_def.extra_offers
	return total


func work_minutes_bonus() -> int:
	var best := 0
	for manager in managers:
		best = maxi(best, manager.class_def.work_minutes_bonus)
	return best


func observation_multiplier() -> float:
	var factor := 1.0
	for manager in managers:
		factor *= manager.scaled(manager.class_def.observation)
	return factor


func payroll(perks: Dictionary) -> int:
	var total := 0
	for manager in managers:
		total += manager.wage
		for perk in manager.perks:
			if perks.has(perk):
				total += perks[perk].daily_cost
	return total


## Satış müdürü sözü fazla veren biriyse ek teklifler kısa süreli gelir.
func overpromises() -> bool:
	for manager in managers:
		if manager.has_trait("overpromise"):
			return true
	return false


## Gün sonu: çalışılan gün artar, huylar zamanı gelince ortaya çıkar; iş çevirenlerin kasadan
## götürdüğü toplam döner.
func end_day() -> int:
	var loss := 0
	for manager in managers:
		manager.days_worked += 1
		if (
			manager.days_worked == ManagerState.TRAIT_REVEAL_DAYS
			and not manager.candidate.hidden_traits.is_empty()
		):
			traits_revealed.emit(manager.id())
		if manager.has_trait("scheming"):
			loss += SCHEMING_DAILY_LOSS
	return loss


static func effect_id(manager_id: StringName) -> StringName:
	return StringName("manager_%s" % manager_id)


static func effect_for(manager: ManagerState) -> ActiveEffect:
	var effect := ActiveEffect.new()
	effect.id = effect_id(manager.id())
	effect.title = manager.class_def.display_name
	effect.days_left = -1
	var speed := manager.class_def.speed
	if manager.has_trait("stubborn"):
		speed = 1.0 + (speed - 1.0) * 0.5
	effect.speed_multiplier = manager.scaled(speed)
	effect.defect_multiplier = manager.scaled(manager.class_def.defect)
	effect.fatigue_multiplier = manager.scaled(manager.class_def.fatigue)
	var morale := manager.class_def.morale_per_day * manager.candidate.manager_strength
	if manager.has_trait("harsh"):
		morale += HARSH_MORALE_PER_DAY
	if manager.has_trait("favoritism"):
		morale += FAVORITISM_MORALE_PER_DAY
	effect.morale_per_day = morale
	return effect
