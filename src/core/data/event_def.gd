class_name EventDef
extends RefCounted
## Bir hikaye olayı (data/events/*.json): ne zaman tetiklenir, kim konuşur, metin ve seçenekler.

const WHEN_MORNING := &"morning"
const WHEN_EVENING := &"evening"


## Kartın bir seçeneği.
class Choice:
	var text: String
	var result: String
	var requirements: StoryRequirements
	var effects: Array[StoryEffectDef] = []


var id: StringName
var day: int
var when: StringName
var requirements: StoryRequirements
var speaker: String
var portrait_color: Color
var title: String
var text: String
var choices: Array[Choice] = []
## Aynı gruptaki olaylardan yalnız koşulu tutan en yüksek öncelikli olanı gelir.
var group: String = ""
var priority: int = 0


static func from_dict(data: Dictionary, reader: DataReader) -> EventDef:
	var event := EventDef.new()
	event.id = StringName(reader.read_string(data, "id"))
	var trigger := reader.read_dict(data, "trigger")
	event.day = reader.read_int(trigger, "day", 1, 1000)
	event.when = StringName(reader.read_string(trigger, "when"))
	if event.when not in [WHEN_MORNING, WHEN_EVENING]:
		reader.add_error("'when' morning ya da evening olmalı")
	var raw_requirements: Dictionary = (
		data.get("requires", {}) if data.get("requires") is Dictionary else {}
	)
	event.requirements = StoryRequirements.from_dict(raw_requirements, reader)
	event.group = reader.read_optional_string(data, "group", "")
	event.priority = reader.read_int(data, "priority", -100, 100) if data.has("priority") else 0
	event.speaker = reader.read_string(data, "speaker")
	event.portrait_color = reader.read_optional_color(data, "portrait", Color(0.45, 0.4, 0.35))
	event.title = reader.read_string(data, "title")
	event.text = reader.read_string(data, "text")
	for raw_choice in reader.read_array(data, "choices"):
		if not raw_choice is Dictionary:
			reader.add_error("'choices' içindeki her öğe nesne olmalı")
			continue
		var choice := Choice.new()
		choice.text = reader.read_string(raw_choice, "text")
		choice.result = reader.read_string(raw_choice, "result")
		var raw_choice_requirements: Dictionary = (
			raw_choice.get("requires", {}) if raw_choice.get("requires") is Dictionary else {}
		)
		choice.requirements = StoryRequirements.from_dict(raw_choice_requirements, reader)
		for raw_effect in reader.read_array(raw_choice, "effects", true):
			if raw_effect is Dictionary:
				choice.effects.append(StoryEffectDef.from_dict(raw_effect, reader))
			else:
				reader.add_error("'effects' içindeki her öğe nesne olmalı")
		event.choices.append(choice)
	return event
