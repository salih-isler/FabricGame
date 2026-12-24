class_name StoryEffectDef
extends RefCounted
## Bir hikaye seçiminin tek bir sonucu. Türler ve alanları:
##   money            amount
##   morale           amount, target ("all" ya da işçi id)
##   effect           süreli etki: id, title, target, days, speed, defect, fatigue, morale_per_day
##   flag             flag
##   accept_order     order (bugünün tekliflerinden kabul edilir)
##   station_downtime station, minutes
##   reveal           worker, stat, width
##   end_game         ending
##   reputation       amount

const TYPES: Array[String] = [
	"money",
	"morale",
	"effect",
	"flag",
	"accept_order",
	"station_downtime",
	"reveal",
	"end_game",
	"reputation",
]

var type: String
var amount: int = 0
var target: StringName = &""
var flag: StringName
var order_id: StringName
var station_id: StringName
var minutes: int = 0
var worker_id: StringName
var stat: StringName
var width: int = 0
var ending_id: StringName
var timed_effect: ActiveEffect


static func from_dict(data: Dictionary, reader: DataReader) -> StoryEffectDef:
	var effect := StoryEffectDef.new()
	effect.type = reader.read_string(data, "type")
	match effect.type:
		"money":
			effect.amount = reader.read_int(data, "amount", -100000000, 100000000)
		"morale":
			effect.amount = reader.read_int(data, "amount", -100, 100)
			var raw_target := reader.read_optional_string(data, "target", "all")
			effect.target = &"" if raw_target == "all" else StringName(raw_target)
		"effect":
			effect.timed_effect = ActiveEffect.from_dict(data, reader)
		"flag":
			effect.flag = StringName(reader.read_string(data, "flag"))
		"accept_order":
			effect.order_id = StringName(reader.read_string(data, "order"))
		"station_downtime":
			effect.station_id = StringName(reader.read_string(data, "station"))
			effect.minutes = reader.read_int(data, "minutes", 1, 10000)
		"reveal":
			effect.worker_id = StringName(reader.read_string(data, "worker"))
			effect.stat = StringName(reader.read_string(data, "stat"))
			effect.width = reader.read_int(data, "width", 0, 100)
		"end_game":
			effect.ending_id = StringName(reader.read_string(data, "ending"))
		"reputation":
			effect.amount = reader.read_int(data, "amount", -100, 100)
		_:
			reader.add_error("bilinmeyen sonuç türü '%s'" % effect.type)
	return effect
