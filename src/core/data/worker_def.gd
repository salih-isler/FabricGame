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
	return worker


func stat(key: StringName) -> int:
	return stats.get(key, 0)
