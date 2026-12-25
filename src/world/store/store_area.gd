class_name StoreArea
extends Node2D
## Fabrikanın yanındaki kendi mağazamız (görüntü). Kapalı, çatılı, tabelalı bir bina; satış önündeki
## meydanda olur: teşhir rafları ve kasa tezgahı binanın önünde durur, müşteriler ana yolun
## kaldırımından gelip raftan alır, kasada öder ("+₺") ya da bulamayıp ("!") yoluna devam eder.
## Taşıyıcı fabrikanın yan kapısından çıkıp ürünleri raflara bırakır. Satış görevlisi işe alınınca
## tezgahın arkasında durur. Bina, meydan ve aradaki kaldırım bu düğümde çizilir; raflar, kasa ve
## insanlar atölyenin sıralı nesne katmanındadır. Hesap yapmaz.

## Fabrika ile mağaza arasındaki kaldırım (hücre).
const GAP := 2
## Bina tabanı (hücre); ön yüzü fabrikanın ön duvarıyla aynı hizada.
const SIZE := Vector2i(5, 4)
const SLOT_COUNT := 4
const WALL_HEIGHT := 88.0
const ROOF_RISE := 40.0
## Aynı anda meydanda en fazla bu kadar müşteri yürür (hızlı oyunda fazlası yalnız yazıyla görünür).
const MAX_CUSTOMERS := 6
const SHELF_PAUSE := 0.5
const WORKER_SCENE := preload("res://src/entities/worker/worker.tscn")
const PAVING_A := Color(0.7, 0.68, 0.64)
const PAVING_B := Color(0.66, 0.64, 0.6)
const WALL_FRONT := Color(0.86, 0.82, 0.74)
const WALL_SIDE := Color(0.74, 0.7, 0.62)
const ROOF := Color(0.36, 0.38, 0.42)
const GLASS := Color(0.55, 0.72, 0.82)
const FRAME := Color(0.3, 0.27, 0.24)
const SIGN_COLOR := Color(0.75, 0.22, 0.18)
const AWNING_A := Color(0.85, 0.3, 0.25)
const AWNING_B := Color(0.96, 0.93, 0.86)
const SALE_COLOR := Color(0.55, 0.95, 0.5)
const CARRIER_COLORS := [Color("#d4ac0d"), Color("#3b2314"), Color("#c68e6a")]
const SELLER_COLORS := [Color("#1f618d"), Color("#2c1f14"), Color("#e8b896")]
const CUSTOMER_SHIRTS := ["#2e86c1", "#a93226", "#7d3c98", "#16a085", "#ca6f1e", "#566573"]
const CUSTOMER_HAIR := ["#1b1b1b", "#5b3a24", "#a04000", "#d5d8dc", "#2c1f14"]
const CUSTOMER_SKIN := ["#e8b896", "#c68e6a", "#d6a77a", "#b97a57"]

var grid: IsoGrid
## Binanın sol üst hücresi (atölye ızgarası koordinatında).
var origin := Vector2i.ZERO
var carrier: Worker
var seller: Worker
var shelves: Array[StoreProp] = []
var counter: StoreProp
var customers: Array[Worker] = []
## Fabrikanın yan kapısı (taşıyıcı buradan çıkar).
var factory_door_inside := Vector2.ZERO
var factory_door_outside := Vector2.ZERO
var _objects: Node2D
var _retail: RetailSystem
var _data: GameData
var _stage := 1
var _depot_point := Vector2.ZERO
var _rng := RandomNumberGenerator.new()


## Izgara değişince (kurulum, genişleme) yerleşim yeniden hesaplanır.
func setup(p_grid: IsoGrid, objects: Node2D) -> void:
	grid = p_grid
	_objects = objects
	origin = Vector2i(grid.size.x + GAP, grid.size.y - SIZE.y)
	_layout()
	queue_redraw()


func bind(retail: RetailSystem, data: GameData, depot_point: Vector2, stage: int) -> void:
	_retail = retail
	_data = data
	_depot_point = depot_point
	_stage = stage
	_create_props()
	retail.shelf_changed.connect(_refresh_shelves)
	retail.customer_served.connect(_on_customer_served)
	retail.customer_missed.connect(_on_customer_missed)
	retail.carrier_departed.connect(_on_carrier_departed)
	retail.carrier_delivered.connect(_on_carrier_delivered.unbind(1))
	retail.salesperson_changed.connect(_refresh_seller)
	_refresh_shelves()
	_refresh_seller()


func set_stage(stage: int) -> void:
	_stage = stage
	_refresh_shelves()


## Bina, meydan ve aradaki kaldırımı kapsayan dünya dikdörtgeni (kamera sınırı için).
func world_rect() -> Rect2:
	var rect := Rect2(_iso(origin.x - GAP, origin.y), Vector2.ZERO)
	rect = rect.expand(_iso(origin.x + SIZE.x + 1, origin.y))
	rect = rect.expand(_iso(origin.x - GAP, grid.size.y + 2))
	rect = rect.expand(_iso(origin.x + SIZE.x + 1, grid.size.y + 2))
	return rect.grow_side(SIDE_TOP, WALL_HEIGHT + ROOF_RISE + 20.0)


## Hücre alanında meydan: binanın önünde, ana yola kadar (hücre i, [i, i+1)).
func plaza_rect() -> Rect2:
	return Rect2(origin.x - GAP, grid.size.y, SIZE.x + GAP + 1, 2)


func cell(abs_cell: Vector2i) -> Vector2:
	return grid.cell_to_world(abs_cell)


func shelf_point(index: int) -> Vector2:
	return cell(Vector2i(origin.x + index, grid.size.y + 1))


func counter_point() -> Vector2:
	return cell(Vector2i(origin.x + SIZE.x - 1, grid.size.y + 1))


func street_west() -> Vector2:
	return cell(Vector2i(origin.x - GAP, grid.size.y + 1))


func street_east() -> Vector2:
	return cell(Vector2i(origin.x + SIZE.x, grid.size.y + 1))


func _iso(fx: float, fy: float) -> Vector2:
	var half := Vector2(grid.tile_size) / 2.0
	return Vector2((fx - fy) * half.x + half.x, (fx + fy) * half.y + half.y)


func _layout() -> void:
	if grid == null:
		return
	for index in shelves.size():
		shelves[index].position = cell(Vector2i(origin.x + index, grid.size.y))
	if counter != null:
		counter.position = cell(Vector2i(origin.x + SIZE.x - 1, grid.size.y))
	if seller != null and counter != null:
		seller.position = counter.position + Vector2(-10, -14)
	if carrier != null and not carrier.is_moving():
		carrier.position = _depot_point


func _create_props() -> void:
	for index in SLOT_COUNT:
		var shelf := StoreProp.new()
		shelf.name = "Shelf%d" % index
		_objects.add_child(shelf)
		shelves.append(shelf)
	counter = StoreProp.new()
	counter.name = "Counter"
	counter.kind = StoreProp.Kind.COUNTER
	_objects.add_child(counter)
	carrier = WORKER_SCENE.instantiate()
	_objects.add_child(carrier)
	var carrier_def := _person(&"store_carrier", _data.config.retail_carrier_name, CARRIER_COLORS)
	carrier.setup(carrier_def, _depot_point)
	seller = WORKER_SCENE.instantiate()
	_objects.add_child(seller)
	var seller_def := _person(&"store_seller", _data.config.retail_salesperson_name, SELLER_COLORS)
	seller.setup(seller_def, Vector2.ZERO)
	seller.hide()
	_layout()


func _person(id: StringName, display_name: String, colors: Array) -> WorkerDef:
	var definition := WorkerDef.new()
	definition.id = id
	definition.display_name = display_name
	definition.shirt_color = colors[0]
	definition.hair_color = colors[1]
	definition.skin_color = colors[2]
	return definition


func _refresh_seller() -> void:
	if seller == null or _retail == null:
		return
	if _retail.has_salesperson and not seller.visible:
		seller.show()
		seller.fade_in()
	seller.working = _retail.has_salesperson


## Raflara bu aşamada istenen ürünler sırayla dizilir; her raf kendi ürününün adedini gösterir.
func _refresh_shelves() -> void:
	if _retail == null:
		return
	var products := _retail.wanted_products(_stage).keys()
	for index in shelves.size():
		var shelf := shelves[index]
		shelf.product_id = products[index] if index < products.size() else &""
		shelf.count = _retail.shelf_count(shelf.product_id) if shelf.product_id != &"" else 0


func _slot_of(product_id: StringName) -> int:
	for index in shelves.size():
		if shelves[index].product_id == product_id:
			return index
	return _rng.randi_range(0, SLOT_COUNT - 1)


func _on_carrier_departed(_products: Array[StringName]) -> void:
	carrier.carrying = true
	var path: Array[Vector2] = [
		factory_door_inside, factory_door_outside, street_west(), shelf_point(0)
	]
	carrier.walk_path(path)


func _on_carrier_delivered() -> void:
	carrier.carrying = false
	var path: Array[Vector2] = [
		street_west(), factory_door_outside, factory_door_inside, _depot_point
	]
	carrier.walk_path(path)


func _on_customer_served(product_id: StringName, price: int) -> void:
	_run_customer(product_id, true, price)


func _on_customer_missed(product_id: StringName) -> void:
	_run_customer(product_id, false, 0)


## Müşteri kaldırımdan gelir, rafa bakar; alırsa kasada öder, almazsa "!" gösterip
## yoluna devam eder.
func _run_customer(product_id: StringName, bought: bool, price: int) -> void:
	if customers.size() >= MAX_CUSTOMERS:
		if bought:
			var at := counter.position + Vector2(0, -60)
			FloatText.spawn(_objects, at, "+%s" % UiFormat.money(price), SALE_COLOR)
		return
	var from_west := _rng.randf() < 0.5
	var start := street_west() if from_west else street_east()
	var finish := street_east() if from_west else street_west()
	var view: Worker = WORKER_SCENE.instantiate()
	_objects.add_child(view)
	view.setup(_customer_def(), start)
	view.get_node("NameLabel").hide()
	view.fade_in()
	customers.append(view)
	var shelf := shelf_point(_slot_of(product_id))
	var to_shelf: Array[Vector2] = [shelf]
	view.walk_path(to_shelf, shelf + Vector2(0, -20))
	await view.arrived
	if not is_instance_valid(view):
		return
	await get_tree().create_timer(SHELF_PAUSE).timeout
	if not is_instance_valid(view):
		return
	if bought:
		var to_counter: Array[Vector2] = [counter_point()]
		view.walk_path(to_counter)
		await view.arrived
		if not is_instance_valid(view):
			return
		var at := view.position + Vector2(0, -60)
		FloatText.spawn(_objects, at, "+%s" % UiFormat.money(price), SALE_COLOR)
	else:
		view.show_bubble(Worker.Bubble.DEFECT)
	var leave: Array[Vector2] = [finish]
	view.walk_path(leave)
	await view.arrived
	if not is_instance_valid(view):
		return
	customers.erase(view)
	view.fade_out()


func _customer_def() -> WorkerDef:
	var definition := WorkerDef.new()
	definition.id = &"customer"
	definition.display_name = ""
	definition.shirt_color = Color(CUSTOMER_SHIRTS[_rng.randi() % CUSTOMER_SHIRTS.size()])
	definition.hair_color = Color(CUSTOMER_HAIR[_rng.randi() % CUSTOMER_HAIR.size()])
	definition.skin_color = Color(CUSTOMER_SKIN[_rng.randi() % CUSTOMER_SKIN.size()])
	return definition


func _draw() -> void:
	if grid == null:
		return
	var half := Vector2(grid.tile_size) / 2.0
	# Fabrika ile mağaza arası kaldırım ve önlerindeki meydan.
	for x in range(origin.x - GAP, origin.x):
		for y in range(origin.y, grid.size.y):
			IsoDraw.diamond(self, cell(Vector2i(x, y)), half, PAVING_B)
	var plaza := plaza_rect()
	for x in range(int(plaza.position.x), int(plaza.end.x)):
		for y in range(int(plaza.position.y), int(plaza.end.y)):
			var color := PAVING_A if (x + y) % 2 == 0 else PAVING_B
			IsoDraw.diamond(self, cell(Vector2i(x, y)), half, color)
	_draw_building()


## Kapalı bina: görünen iki duvar (ön ve sağ), beşik çatı, tabela, vitrin, kapı ve tente.
func _draw_building() -> void:
	var x0 := origin.x - 0.5
	var y0 := origin.y - 0.5
	var x1 := x0 + SIZE.x
	var y1 := y0 + SIZE.y
	var up := Vector2(0, -WALL_HEIGHT)
	var front_a := _iso(x0, y1)
	var front_b := _iso(x1, y1)
	var side_a := _iso(x1, y0)
	draw_colored_polygon(
		PackedVector2Array([front_a, front_b, front_b + up, front_a + up]), WALL_FRONT
	)
	draw_colored_polygon(
		PackedVector2Array([side_a, front_b, front_b + up, side_a + up]), WALL_SIDE
	)
	_draw_windows(x0, y1)
	_draw_awning(front_a, front_b, up)
	_draw_sign(front_a, front_b, up)
	# Beşik çatı: mahya binanın uzun kenarı (x) boyunca.
	var my := (y0 + y1) / 2.0
	var ridge := Vector2(0, -WALL_HEIGHT - ROOF_RISE)
	var r0 := _iso(x0, my) + ridge
	var r1 := _iso(x1, my) + ridge
	draw_colored_polygon(PackedVector2Array([front_a + up, front_b + up, r1, r0]), ROOF)
	draw_colored_polygon(PackedVector2Array([side_a + up, front_b + up, r1]), ROOF.darkened(0.25))
	draw_line(r0, r1, ROOF.darkened(0.4), 2.0)


## Vitrin camları; ortadaki hücre kapı.
func _draw_windows(x0: float, y1: float) -> void:
	var door := SIZE.x / 2
	for i in SIZE.x:
		var a := _iso(x0 + i + 0.12, y1)
		var b := _iso(x0 + i + 0.88, y1)
		var low := Vector2(0, 0) if i == door else Vector2(0, -8)
		var high := Vector2(0, -WALL_HEIGHT * 0.62)
		draw_colored_polygon(PackedVector2Array([a + low, b + low, b + high, a + high]), FRAME)
		var inset := Vector2(0, 3)
		var a2 := a.lerp(b, 0.06)
		var b2 := a.lerp(b, 0.94)
		var glass := GLASS.darkened(0.25) if i == door else GLASS
		draw_colored_polygon(
			PackedVector2Array(
				[a2 + low - inset, b2 + low - inset, b2 + high + inset, a2 + high + inset]
			),
			glass
		)


func _draw_awning(front_a: Vector2, front_b: Vector2, up: Vector2) -> void:
	var top := up * 0.66
	var stripes := SIZE.x * 2
	for i in stripes:
		var a := front_a.lerp(front_b, i / float(stripes)) + top
		var b := front_a.lerp(front_b, (i + 1) / float(stripes)) + top
		var drop := Vector2(-8, 12)
		var color := AWNING_A if i % 2 == 0 else AWNING_B
		draw_colored_polygon(PackedVector2Array([a, b, b + drop, a + drop]), color)


func _draw_sign(front_a: Vector2, front_b: Vector2, up: Vector2) -> void:
	var sign_a := front_a.lerp(front_b, 0.12) + up * 0.96
	var sign_b := front_a.lerp(front_b, 0.88) + up * 0.96
	var sign_h := Vector2(0, 24)
	draw_colored_polygon(
		PackedVector2Array([sign_a, sign_b, sign_b + sign_h, sign_a + sign_h]), SIGN_COLOR
	)
	var along := (sign_b - sign_a).normalized()
	draw_set_transform_matrix(Transform2D(along, Vector2.DOWN, sign_a + sign_h * 0.8))
	var text_x := sign_a.distance_to(sign_b) * 0.3
	draw_string(
		ThemeDB.fallback_font,
		Vector2(text_x, 0),
		"MAĞAZA",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		18,
		Color.WHITE
	)
	draw_set_transform_matrix(Transform2D.IDENTITY)
