class_name OutsideWorld
extends Node2D
## Fabrika ile mağazanın çevresindeki dünya (yalnız görüntü): çimen, yollar ve kaldırımlar,
## evler ve ağaçlar. Her şeyin altında çizilir. Yerleşim fabrika ızgarasına ve mağazanın yerine
## göre hesaplanır; genişlemede yeniden kurulur. Rastgelelik sabit tohumludur (her açılışta aynı).

## Dünyanın fabrika çevresine taşan kısmı (hücre).
const MARGIN := 10
const GRASS_OVERSCAN := 24.0
const ROAD_LINE := Color(0.92, 0.86, 0.4)
const HOUSE_VARIANTS := 3
const TREE_VARIANTS := 4
const SEED := 1907

var grid: IsoGrid
## Mağazanın sol üst hücresi ve boyutu (atölye ızgarası koordinatında).
var store_origin := Vector2i.ZERO
var store_size := Vector2i(5, 5)
## Kamyon yolunun ortası (x, kesirli hücre).
var truck_lane_x := 2.0
var _roads: Array[Rect2] = []
var _houses: Array[Rect2i] = []
var _trees: Array[Vector2] = []


func setup(
	p_grid: IsoGrid, p_store_origin: Vector2i, p_store_size: Vector2i, p_truck_lane_x: float
) -> void:
	grid = p_grid
	store_origin = p_store_origin
	store_size = p_store_size
	truck_lane_x = p_truck_lane_x
	_plan()
	queue_redraw()


## Dünyanın kapladığı dikdörtgen (kamera gezinme sınırı için).
func world_rect() -> Rect2:
	var area := _area()
	var rect := Rect2(_iso(area.position.x, area.position.y), Vector2.ZERO)
	for corner in [
		Vector2(area.end.x, area.position.y), Vector2(area.position.x, area.end.y), area.end
	]:
		rect = rect.expand(_iso(corner.x, corner.y))
	return rect


## Hücre alanı (kesirli hücre koordinatı).
func _area() -> Rect2:
	var east := store_origin.x + store_size.x + MARGIN
	return Rect2(-MARGIN, -MARGIN, east + MARGIN, grid.size.y + 2 * MARGIN)


func _iso(fx: float, fy: float) -> Vector2:
	var half := Vector2(grid.tile_size) / 2.0
	return Vector2((fx - fy) * half.x + half.x, (fx + fy) * half.y + half.y)


## Yollar, evler ve ağaçlar: binaların, yolların ve kaldırımların üstüne gelmezler.
func _plan() -> void:
	var gy := grid.size.y
	var area := _area()
	var east_end := store_origin.x + store_size.x + 3
	_roads = [
		# Fabrikanın ve mağazanın önündeki ana yol (x boyunca).
		Rect2(area.position.x, gy + 2, area.size.x, 2),
		# Kamyon yolu: kargo rampasının önünden ana yola.
		Rect2(truck_lane_x - 0.5, gy + 0.6, 2, 1.4),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	_houses.clear()
	# Kuzeyde, fabrikanın ve mağazanın arkasında bir sıra ev.
	var x := -MARGIN + 1
	while x < east_end:
		_try_house(Rect2i(x, -6, rng.randi_range(2, 3), 2))
		x += rng.randi_range(4, 5)
	# Güneyde, ana yolun karşısında.
	x = -MARGIN + 1
	while x < east_end + 4:
		_try_house(Rect2i(x, gy + 5, rng.randi_range(2, 3), 2))
		x += rng.randi_range(4, 6)
	# Doğuda, yolun ötesinde.
	var y := -MARGIN + 2
	while y < gy:
		_try_house(Rect2i(east_end + 2, y, 2, rng.randi_range(2, 3)))
		y += rng.randi_range(4, 5)
	_trees.clear()
	for i in 220:
		var spot := Vector2(
			rng.randf_range(area.position.x + 0.5, area.end.x - 0.5),
			rng.randf_range(area.position.y + 0.5, area.end.y - 0.5)
		)
		if _is_free(spot, 0.8):
			_trees.append(spot)
	_trees.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x + a.y < b.x + b.y)


func _try_house(cells: Rect2i) -> void:
	var rect := Rect2(cells.position, cells.size)
	for road in _roads:
		if road.grow(0.6).intersects(rect):
			return
	if _blocked_by_buildings(rect.grow(1.0)):
		return
	_houses.append(cells)


func _blocked_by_buildings(rect: Rect2) -> bool:
	# Hücre alanında (hücre i, [i, i+1) aralığıdır): fabrika + rampa, mağaza + aradaki kaldırım.
	var factory := Rect2(-2, -2, grid.size.x + 2, grid.size.y + 3)
	# Mağaza binası + aradaki kaldırım + önündeki meydan (ana yola kadar).
	var store := Rect2(
		Vector2(store_origin) - Vector2(2, 0),
		Vector2(store_size.x + 3, grid.size.y + 2 - store_origin.y)
	)
	return rect.intersects(factory) or rect.intersects(store)


func _is_free(spot: Vector2, radius: float) -> bool:
	var probe := Rect2(spot - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	if _blocked_by_buildings(probe):
		return false
	for road in _roads:
		if road.grow(0.4).intersects(probe):
			return false
	for house in _houses:
		if Rect2(house.position, house.size).grow(0.6).intersects(probe):
			return false
	return true


func _draw() -> void:
	if grid == null:
		return
	# Çimen gezinme alanının çok dışına taşar; ekranın köşelerinde boşluk kalmaz.
	IsoDraw.ground(self, grid, _area().grow(GRASS_OVERSCAN), "grass")
	# Önce bütün kaldırımlar, sonra asfalt, en son şerit çizgileri: kavşaklar üst üste binmez.
	for road in _roads:
		IsoDraw.ground(self, grid, _stretched(road).grow(0.25), "paving")
	for road in _roads:
		IsoDraw.ground(self, grid, _stretched(road), "asphalt")
	_draw_lane_marks(_roads[0])
	_draw_items()


## Ana yol çimenle birlikte görünen alanın dışına uzar.
func _stretched(road: Rect2) -> Rect2:
	if road != _roads[0]:
		return road
	return road.grow_individual(GRASS_OVERSCAN, 0, GRASS_OVERSCAN, 0)


## Orta şerit çizgisi: uzun kenar boyunca kesik kesik; kamyon yolunun kavşağında kesilir.
func _draw_lane_marks(road: Rect2) -> void:
	var along_x := road.size.x >= road.size.y
	var length := road.size.x if along_x else road.size.y
	var mid := road.get_center()
	var steps := int(length)
	for i in steps:
		if i % 2 == 1:
			continue
		var t0 := road.position.x + i if along_x else road.position.y + i
		if along_x and absf(t0 - (truck_lane_x + 0.5)) < 1.5:
			continue
		var a := Vector2(t0, mid.y) if along_x else Vector2(mid.x, t0)
		var b := a + (Vector2(0.6, 0) if along_x else Vector2(0, 0.6))
		draw_line(_iso(a.x - 0.5, a.y - 0.5), _iso(b.x - 0.5, b.y - 0.5), ROAD_LINE, 2.0)


## Evler ve ağaçlar derinliğe göre (arkadan öne) sırayla çizilir.
func _draw_items() -> void:
	var items: Array[Array] = []
	for house in _houses:
		items.append([house.position.x + house.size.x + house.position.y + house.size.y, house])
	for tree in _trees:
		items.append([tree.x + tree.y + 0.5, tree])
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for item in items:
		if item[1] is Rect2i:
			_draw_house(item[1])
		else:
			_draw_tree(item[1])


func _draw_house(cells: Rect2i) -> void:
	var index := absi(cells.position.x * 7 + cells.position.y * 13)
	var sprite := "house_%dx%d_%d" % [cells.size.x, cells.size.y, index % HOUSE_VARIANTS]
	var center := Vector2(cells.position) + (Vector2(cells.size) - Vector2.ONE) / 2.0
	SpriteBank.draw(self, sprite, _iso(center.x, center.y))


func _draw_tree(spot: Vector2) -> void:
	var index := int(absf(spot.x * 31.0 + spot.y * 17.0))
	var size := 0.9 + (index % 5) * 0.1
	var sprite := "tree_%d" % (index % TREE_VARIANTS)
	SpriteBank.draw(self, sprite, _iso(spot.x - 0.5, spot.y - 0.5), Color.WHITE, size)
