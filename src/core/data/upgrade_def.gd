class_name UpgradeDef
extends RefCounted
## Satın alınabilir bir eklenti (data/upgrades/*.json): not defteri, kart basma sistemi...
## Etkiler: gözlem çarpanı, değerleri doğrudan açma ve aralığı daraltma.

var id: StringName
var display_name: String
var description: String
var price: int
var unlock_day: int
## İşçi izlemenin verdiği bilgi bu katla çarpılır.
var observation_multiplier: float = 1.0
## Satın alınınca hemen açılan değerler ve açılış genişlikleri: stat → genişlik.
var reveal: Dictionary[StringName, int] = {}


static func from_dict(data: Dictionary, reader: DataReader) -> UpgradeDef:
	var upgrade := UpgradeDef.new()
	upgrade.id = StringName(reader.read_string(data, "id"))
	upgrade.display_name = reader.read_string(data, "name")
	upgrade.description = reader.read_string(data, "description")
	upgrade.price = reader.read_int(data, "price", 0, 100000000)
	upgrade.unlock_day = reader.read_int(data, "unlock_day", 1, 1000)
	var effects := reader.read_dict(data, "effects")
	if effects.has("observation_multiplier"):
		upgrade.observation_multiplier = reader.read_float(
			effects, "observation_multiplier", 1.0, 10.0
		)
	var reveal: Dictionary = (
		effects.get("reveal", {}) if effects.get("reveal") is Dictionary else {}
	)
	for stat in reveal:
		if StringName(stat) not in WorkerDef.STAT_KEYS:
			reader.add_error("bilinmeyen değer '%s'" % stat)
			continue
		upgrade.reveal[StringName(stat)] = reader.read_int(reveal, stat, 0, 100)
	return upgrade
