class_name WorldMapData
extends RefCounted
## Dünya haritasının ülke sınırları (data/config/world_map.json, tools/map ile üretilir).
## Bütün noktalar 0–1 aralığındadır; MarketDef.map_position aynı düzeni kullanır.

const PATH := "res://data/config/world_map.json"

static var _shared: WorldMapData

## En / boy oranı.
var aspect := 2.0
## Kayseri.
var home := Vector2.ZERO
## Büyükten küçüğe kara parçaları: başka bir ülkenin içindekiler üstte çizilsin.
var lands: Array[Land] = []


class Land:
	extends RefCounted
	var country: StringName
	var points: PackedVector2Array
	var bounds: Rect2


## Dosya bir kez okunur.
static func shared() -> WorldMapData:
	if _shared == null:
		_shared = load_from(PATH)
	return _shared


static func load_from(path: String) -> WorldMapData:
	var result := WorldMapData.new()
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not raw is Dictionary:
		push_error("Dünya haritası okunamadı: %s" % path)
		return result
	var scale := float(raw.scale)
	result.aspect = float(raw.aspect)
	result.home = Vector2(raw.home[0], raw.home[1])
	for country: Dictionary in raw.countries:
		for ring: Array in country.rings:
			var land := Land.new()
			land.country = StringName(country.id)
			for index in range(0, ring.size(), 2):
				land.points.append(Vector2(ring[index], ring[index + 1]) / scale)
			land.bounds = Rect2(land.points[0], Vector2.ZERO)
			for point in land.points:
				land.bounds = land.bounds.expand(point)
			result.lands.append(land)
	result.lands.sort_custom(
		func(a: Land, b: Land) -> bool: return a.bounds.get_area() > b.bounds.get_area()
	)
	return result


## Noktanın içinde olduğu ülke; denizde boş döner.
func country_at(point: Vector2) -> StringName:
	for index in range(lands.size() - 1, -1, -1):
		var land := lands[index]
		if land.bounds.has_point(point) and Geometry2D.is_point_in_polygon(point, land.points):
			return land.country
	return &""
