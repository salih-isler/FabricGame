class_name WorkerDef
extends RefCounted
## Bir işçinin tanımı (data/workers/*.json). Değerler gerçek ve gizlidir;
## oyuncu bunları doğrudan görmez (görev 2.1).

const STAT_KEYS: Array[StringName] = [&"speed", &"attention", &"stamina", &"morale", &"teamwork"]
const STAT_MIN := 0
const STAT_MAX := 100

var id: StringName
var display_name: String
var age: int
var daily_wage: int
var stats: Dictionary[StringName, int] = {}
var traits: Array[String] = []
var first_impression: String
var shirt_color: Color
var hair_color: Color
var skin_color: Color


static func from_dict(data: Dictionary, reader: DataReader) -> WorkerDef:
	var worker := WorkerDef.new()
	worker.id = StringName(reader.read_string(data, "id"))
	worker.display_name = reader.read_string(data, "name")
	worker.age = reader.read_int(data, "age", 15, 80)
	worker.daily_wage = reader.read_int(data, "daily_wage", 0, 1000000)
	var raw_stats := reader.read_dict(data, "stats")
	for key in STAT_KEYS:
		worker.stats[key] = reader.read_int(raw_stats, key, STAT_MIN, STAT_MAX)
	worker.traits = reader.read_string_array(data, "traits")
	worker.first_impression = reader.read_string(data, "first_impression")
	var looks: Dictionary = (
		data.get("appearance", {}) if data.get("appearance") is Dictionary else {}
	)
	worker.shirt_color = reader.read_optional_color(looks, "shirt", Color(0.4, 0.45, 0.55))
	worker.hair_color = reader.read_optional_color(looks, "hair", Color(0.2, 0.15, 0.1))
	worker.skin_color = reader.read_optional_color(looks, "skin", Color(0.85, 0.65, 0.5))
	return worker


func stat(key: StringName) -> int:
	return stats.get(key, 0)
