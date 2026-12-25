class_name StorySystem
extends RefCounted
## Hikaye olayları ve bayrakları (görev 2.5). Sabah ve akşam, o güne ait ve koşulu tutan
## olaylar kuyruğa girer. Oyuncu bir seçenek seçince sonuçları oturum uygular.
## Bir olay en fazla bir kez görülür.

signal event_queued(event: EventDef)
signal event_resolved(event: EventDef, choice: EventDef.Choice)

## Hikaye kapalıyken de gelen grup: oyunu bitiren 28. gün kartları.
const FINAL_GROUP := "final"

var flags: Array[StringName] = []
var seen: Array[StringName] = []
var pending: Array[EventDef] = []
var _data: GameData


func _init(data: GameData) -> void:
	_data = data


## O gün ve anda tetiklenen, daha önce görülmemiş ve koşulu tutan olayları kuyruğa ekler.
## Aynı gruptaki olaylardan yalnız koşulu tutan en yüksek öncelikli olan gelir (sonlar gibi).
func check(day: int, when: StringName, context: StoryContext) -> void:
	var chosen_in_group: Dictionary[String, EventDef] = {}
	var ungrouped: Array[EventDef] = []
	for event in _data.events_at(day, when):
		if event.id in seen or event in pending:
			continue
		if not _data.config.story_enabled and event.group != FINAL_GROUP:
			continue
		if not event.requirements.is_met(context):
			continue
		if event.group == "":
			ungrouped.append(event)
		elif (
			not chosen_in_group.has(event.group)
			or event.priority > chosen_in_group[event.group].priority
		):
			chosen_in_group[event.group] = event
	for event in ungrouped:
		pending.append(event)
		event_queued.emit(event)
	for group in chosen_in_group:
		pending.append(chosen_in_group[group])
		event_queued.emit(chosen_in_group[group])


func has_pending() -> bool:
	return not pending.is_empty()


func current() -> EventDef:
	return pending[0] if not pending.is_empty() else null


func is_choice_available(choice: EventDef.Choice, context: StoryContext) -> bool:
	return choice.requirements.is_met(context)


## Mevcut olayı kapatır; seçilen seçenek döndürülür (sonuçları oturum uygular).
func resolve_current(choice_index: int) -> EventDef.Choice:
	var event := current()
	if event == null or choice_index < 0 or choice_index >= event.choices.size():
		return null
	var choice := event.choices[choice_index]
	pending.pop_front()
	seen.append(event.id)
	event_resolved.emit(event, choice)
	return choice


func set_flag(flag: StringName) -> void:
	if flag not in flags:
		flags.append(flag)


func has_flag(flag: StringName) -> bool:
	return flag in flags
