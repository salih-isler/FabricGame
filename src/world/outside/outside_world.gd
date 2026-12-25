class_name OutsideWorld
extends Node2D
## Fabrika ile mağazanın çevresindeki dünya (yalnız görüntü): çimen, yollar ve kaldırımlar,
## evler ve ağaçlar. Her şeyin altında çizilir. Yerleşim fabrika ızgarasına ve mağazanın yerine
## göre hesaplanır; genişlemede yeniden kurulur. Rastgelelik sabit tohumludur (her açılışta aynı).

## Dünyanın fabrika çevresine taşan kısmı (hücre).
const MARGIN := 10
const GRASS_A := Color(0.42, 0.6, 0.32)
const GRASS_B := Color(0.39, 0.57, 0.3)
const ROAD := Color(0.3, 0.31, 0.33)
const ROAD_LINE := Color(0.92, 0.86, 0.4)
const SIDEWALK := Color(0.64, 0.64, 0.62)
const TRUNK := Color(0.42, 0.3, 0.2)
const LEAVES := [Color(0.25, 0.48, 0.24), Color(0.3, 0.55, 0.27), Color(0.22, 0.42, 0.22)]
const HOUSE_WALLS := [
	Color(0.9, 0.85, 0.74), Color(0.86, 0.76, 0.62), Color(0.8, 0.82, 0.78), Color(0.92, 0.8, 0.7)
]
const ROOFS := [Color(0.68, 0.28, 0.2), Color(0.55, 0.25, 0.2), Color(0.45, 0.32, 0.28)]
const WINDOW := Color(0.62, 0.8, 0.9)
const DOOR := Color(0.4, 0.28, 0.18)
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
		_try_house(Rect2i(x, -5, rng.randi_range(2, 3), 2))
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
	var factory := Rect2(0, 0, grid.size.x, grid.size.y + 1)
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
	var area := _area()
	var half := Vector2(grid.tile_size) / 2.0
	for cx in range(int(area.position.x), int(area.end.x)):
		for cy in range(int(area.position.y), int(area.end.y)):
			IsoDraw.diamond(self, _iso(cx, cy), half, GRASS_A if (cx + cy) % 2 == 0 else GRASS_B)
	# Önce bütün kaldırımlar, sonra asfalt, en son şerit çizgileri: kavşaklar üst üste binmez.
	for road in _roads:
		var walk := road.grow(0.25)
		draw_colored_polygon(
			_quad(walk.position.x, walk.position.y, walk.end.x, walk.end.y), SIDEWALK
		)
	for road in _roads:
		draw_colored_polygon(_quad(road.position.x, road.position.y, road.end.x, road.end.y), ROAD)
	_draw_lane_marks(_roads[0])
	_draw_items()


func _quad(fx0: float, fy0: float, fx1: float, fy1: float) -> PackedVector2Array:
	# Hücre kenarları merkezden yarım hücre uzaktadır.
	return PackedVector2Array(
		[
			_iso(fx0 - 0.5, fy0 - 0.5),
			_iso(fx1 - 0.5, fy0 - 0.5),
			_iso(fx1 - 0.5, fy1 - 0.5),
			_iso(fx0 - 0.5, fy1 - 0.5),
		]
	)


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
	var wall: Color = HOUSE_WALLS[index % HOUSE_WALLS.size()]
	var roof: Color = ROOFS[index % ROOFS.size()]
	var x0 := cells.position.x - 0.5
	var y0 := cells.position.y - 0.5
	var x1 := x0 + cells.size.x
	var y1 := y0 + cells.size.y
	var h := 58.0
	var up := Vector2(0, -h)
	var left := PackedVector2Array(
		[_iso(x0, y1), _iso(x1, y1), _iso(x1, y1) + up, _iso(x0, y1) + up]
	)
	var right := PackedVector2Array(
		[_iso(x1, y0), _iso(x1, y1), _iso(x1, y1) + up, _iso(x1, y0) + up]
	)
	draw_colored_polygon(left, wall.darkened(0.12))
	draw_colored_polygon(right, wall.darkened(0.28))
	# Pencereler ve kapı ön yüzde.
	for i in cells.size.x:
		var a := _iso(x0 + i + 0.25, y1) + up * 0.75
		var b := _iso(x0 + i + 0.75, y1) + up * 0.75
		draw_colored_polygon(
			PackedVector2Array([a, b, b + Vector2(0, 16), a + Vector2(0, 16)]), WINDOW
		)
	var d0 := _iso(x0 + 0.35, y1)
	var d1 := _iso(x0 + 0.65, y1)
	draw_colored_polygon(
		PackedVector2Array([d0, d1, d1 + Vector2(0, -26), d0 + Vector2(0, -26)]), DOOR
	)
	# Beşik çatı: mahya uzun kenar boyunca.
	var ridge_h := Vector2(0, -h - 28)
	if cells.size.x >= cells.size.y:
		var my := (y0 + y1) / 2.0
		var r0 := _iso(x0, my) + ridge_h
		var r1 := _iso(x1, my) + ridge_h
		draw_colored_polygon(
			PackedVector2Array([_iso(x0, y1) + up, _iso(x1, y1) + up, r1, r0]), roof
		)
		draw_colored_polygon(
			PackedVector2Array([_iso(x1, y0) + up, _iso(x1, y1) + up, r1]), roof.darkened(0.25)
		)
	else:
		var mx := (x0 + x1) / 2.0
		var r0 := _iso(mx, y0) + ridge_h
		var r1 := _iso(mx, y1) + ridge_h
		draw_colored_polygon(
			PackedVector2Array([_iso(x1, y0) + up, _iso(x1, y1) + up, r1, r0]), roof.darkened(0.25)
		)
		draw_colored_polygon(PackedVector2Array([_iso(x0, y1) + up, _iso(x1, y1) + up, r1]), roof)


func _draw_tree(spot: Vector2) -> void:
	var base := _iso(spot.x - 0.5, spot.y - 0.5)
	var index := int(absf(spot.x * 31.0 + spot.y * 17.0))
	var leaves: Color = LEAVES[index % LEAVES.size()]
	var size := 0.85 + (index % 5) * 0.08
	draw_colored_polygon(IsoDraw.ellipse_points(base, 16.0 * size), Color(0, 0, 0, 0.18))
	draw_line(base, base + Vector2(0, -22 * size), TRUNK, 5.0)
	draw_circle(base + Vector2(0, -34 * size), 17.0 * size, leaves.darkened(0.1))
	draw_circle(base + Vector2(-6, -40) * size, 12.0 * size, leaves)
	draw_circle(base + Vector2(7, -38) * size, 11.0 * size, leaves.lightened(0.08))
