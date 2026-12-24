class_name UpgradeDef
extends RefCounted
## Satın alınabilir bir eklenti (data/upgrades/*.json): not defteri, kart basma sistemi...
## Etkiler: gözlem çarpanı, değerleri doğrudan açma ve aralığı daraltma.

var id: StringName
var display_name: String
var description: String
var price: int
var unlock_day: int
## Satın alınabildiği en erken büyüme aşaması.
var stage: int = 1
## Depo kapasitesine eklenen ürün sayısı.
var storage: int = 0
## Günlük teslimat kapasitesine eklenen ürün sayısı.
var delivery: int = 0
## Günlük teklif sayısına eklenen (satış için).
var extra_offers: int = 0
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
	if data.has("stage"):
		upgrade.stage = reader.read_int(data, "stage", 1, 10)
	var effects := reader.read_dict(data, "effects")
	if effects.has("observation_multiplier"):
		upgrade.observation_multiplier = reader.read_float(
			effects, "observation_multiplier", 1.0, 10.0
		)
	if effects.has("storage"):
		upgrade.storage = reader.read_int(effects, "storage", 0, 100000)
	if effects.has("delivery"):
		upgrade.delivery = reader.read_int(effects, "delivery", 0, 100000)
	if effects.has("extra_offers"):
		upgrade.extra_offers = reader.read_int(effects, "extra_offers", 0, 20)
	var reveal: Dictionary = (
		effects.get("reveal", {}) if effects.get("reveal") is Dictionary else {}
	)
	for stat in reveal:
		if StringName(stat) not in WorkerDef.STAT_KEYS:
			reader.add_error("bilinmeyen değer '%s'" % stat)
			continue
		upgrade.reveal[StringName(stat)] = reader.read_int(reveal, stat, 0, 100)
	return upgrade
