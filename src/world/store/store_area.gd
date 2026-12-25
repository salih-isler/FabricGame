class_name StoreArea
extends Node2D
## Fabrikanın yanındaki kendi mağazamız (görüntü). Zemini, alçak arka duvarları, tabelayı,
## kaldırımı ve sokağı bu düğüm çizer; raflar, kasa, müşteriler ve taşıyıcı atölyenin sıralı nesne
## katmanına eklenir. Mağaza sisteminin sinyallerini dinler: müşteri sokaktan gelir, rafa yürür;
## alırsa kasaya gidip "+₺" yazısıyla çıkar, bulamazsa "!" ile döner. Taşıyıcı depodan elinde
## koliyle yan kapıdan girer. Hesap yapmaz.

## Fabrika ile mağaza arasındaki kaldırım (hücre).
const GAP := 2
const SIZE := Vector2i(5, 5)
const WORKER_SCENE := preload("res://src/entities/worker/worker.tscn")
const SLOT_COUNT := 4
const WALL_HEIGHT := 70.0
## Ön duvarlar içerisi görünsün diye alçak.
const FRONT_WALL_HEIGHT := 26.0
## Müşteri girişi: ön sol duvardaki bu hücre boş.
const ENTRANCE_X := 2
## Aynı anda dükkânda en fazla bu kadar müşteri yürür (hızlı oyunda fazlası yalnız yazıyla görünür).
const MAX_CUSTOMERS := 6
const SHELF_PAUSE := 0.5
const FLOOR_LIGHT := Color(0.86, 0.8, 0.68)
const FLOOR_DARK := Color(0.8, 0.74, 0.62)
const WALL_LEFT := Color(0.72, 0.78, 0.74)
const WALL_RIGHT := Color(0.62, 0.68, 0.64)
const WALL_CAP := Color(0.4, 0.45, 0.42)
const SIDEWALK := Color(0.62, 0.62, 0.6)
const SIGN_COLOR := Color(0.75, 0.22, 0.18)
const AWNING_A := Color(0.85, 0.3, 0.25)
const AWNING_B := Color(0.96, 0.93, 0.86)
const SALE_COLOR := Color(0.55, 0.95, 0.5)
const CARRIER_COLORS := [Color("#d4ac0d"), Color("#3b2314"), Color("#c68e6a")]
const CUSTOMER_SHIRTS := ["#2e86c1", "#a93226", "#7d3c98", "#16a085", "#ca6f1e", "#566573"]
const CUSTOMER_HAIR := ["#1b1b1b", "#5b3a24", "#a04000", "#d5d8dc", "#2c1f14"]
const CUSTOMER_SKIN := ["#e8b896", "#c68e6a", "#d6a77a", "#b97a57"]

var grid: IsoGrid
## Mağazanın sol üst köşe hücresi (atölye ızgarası koordinatında).
var origin := Vector2i.ZERO
var carrier: Worker
var shelves: Array[StoreProp] = []
var counter: StoreProp
var customers: Array[Worker] = []
var front_walls: Array[WallSegment] = []
## Fabrikanın yan kapısı (taşıyıcı buradan çıkıp mağazaya gider).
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
	origin = Vector2i(grid.size.x + GAP, 0)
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
	_refresh_shelves()


func set_stage(stage: int) -> void:
	_stage = stage
	_refresh_shelves()


## Mağaza, kaldırım ve sokağı kapsayan dünya dikdörtgeni (kamera sınırı için).
func world_rect() -> Rect2:
	var rect := Rect2(cell(Vector2i(0, 0)), Vector2.ZERO)
	for corner in [Vector2i(-GAP, -1), Vector2i(SIZE.x + 1, -1), Vector2i(-GAP, SIZE.y + 3)]:
		rect = rect.expand(cell(corner))
	rect = rect.expand(cell(Vector2i(SIZE.x + 2, SIZE.y + 3)))
	return rect.grow_side(SIDE_TOP, WALL_HEIGHT + 40.0)


## Mağazaya göre (0,0 sol üst köşe) hücrenin dünya noktası.
func cell(local: Vector2i) -> Vector2:
	return grid.cell_to_world(origin + local)


func shelf_point(index: int) -> Vector2:
	return cell(Vector2i(1 + index, 1))


func counter_point() -> Vector2:
	return cell(Vector2i(3, 3))


func door_inside() -> Vector2:
	return cell(Vector2i(2, SIZE.y - 1))


func door_outside() -> Vector2:
	return cell(Vector2i(2, SIZE.y))


## Taşıyıcının yan kapısı (fabrika tarafı).
func side_door_inside() -> Vector2:
	return cell(Vector2i(0, 2))


func side_door_outside() -> Vector2:
	return cell(Vector2i(-1, 2))


func _layout() -> void:
	if grid == null:
		return
	_build_front_walls()
	for index in shelves.size():
		shelves[index].position = cell(Vector2i(1 + index, 0))
	if counter != null:
		counter.position = cell(Vector2i(4, 3))
	if carrier != null and not carrier.is_moving():
		carrier.position = _depot_point


## Ön iki duvar, hücre hücre (derinlik sırasına girsin diye); girişte boşluk.
func _build_front_walls() -> void:
	for wall in front_walls:
		if is_instance_valid(wall):
			wall.queue_free()
	front_walls.clear()
	if _objects == null:
		return
	var half := Vector2(grid.tile_size) / 2.0
	for x in SIZE.x:
		if x == ENTRANCE_X:
			continue
		var c := cell(Vector2i(x, SIZE.y - 1))
		_add_wall(c + Vector2(-half.x, 0), c + Vector2(0, half.y), WALL_LEFT)
	for y in SIZE.y:
		var c := cell(Vector2i(SIZE.x - 1, y))
		_add_wall(c + Vector2(half.x, 0), c + Vector2(0, half.y), WALL_RIGHT)


func _add_wall(a: Vector2, b: Vector2, color: Color) -> void:
	var wall := WallSegment.make(a, b, FRONT_WALL_HEIGHT, color, WALL_CAP)
	_objects.add_child(wall)
	front_walls.append(wall)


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
	carrier.setup(_carrier_def(), _depot_point)
	_layout()


func _carrier_def() -> WorkerDef:
	var definition := WorkerDef.new()
	definition.id = &"store_carrier"
	definition.display_name = _data.config.retail_carrier_name
	definition.shirt_color = CARRIER_COLORS[0]
	definition.hair_color = CARRIER_COLORS[1]
	definition.skin_color = CARRIER_COLORS[2]
	return definition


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
		factory_door_inside,
		factory_door_outside,
		side_door_outside(),
		side_door_inside(),
		shelf_point(0)
	]
	carrier.walk_path(path)


func _on_carrier_delivered() -> void:
	carrier.carrying = false
	var path: Array[Vector2] = [
		side_door_inside(),
		side_door_outside(),
		factory_door_outside,
		factory_door_inside,
		_depot_point
	]
	carrier.walk_path(path)


func _on_customer_served(product_id: StringName, price: int) -> void:
	_run_customer(product_id, true, price)


func _on_customer_missed(product_id: StringName) -> void:
	_run_customer(product_id, false, 0)


## Müşteri sokaktan gelir, rafa bakar; alırsa kasaya gidip öder, almazsa "!" gösterip çıkar.
func _run_customer(product_id: StringName, bought: bool, price: int) -> void:
	if customers.size() >= MAX_CUSTOMERS:
		if bought:
			FloatText.spawn(
				_objects,
				counter.position + Vector2(0, -60),
				"+%s" % UiFormat.money(price),
				SALE_COLOR
			)
		return
	var view: Worker = WORKER_SCENE.instantiate()
	_objects.add_child(view)
	var street := cell(Vector2i(_rng.randi_range(-1, 3), SIZE.y + 2))
	view.setup(_customer_def(), street)
	view.get_node("NameLabel").hide()
	view.fade_in()
	customers.append(view)
	var shelf := shelf_point(_slot_of(product_id))
	var to_shelf: Array[Vector2] = [door_outside(), door_inside(), shelf]
	view.walk_path(to_shelf, shelf + Vector2(0, -20))
	await view.arrived
	if not is_instance_valid(view):
		return
	await get_tree().create_timer(SHELF_PAUSE).timeout
	if not is_instance_valid(view):
		return
	var leave: Array[Vector2] = [
		door_inside(), door_outside(), cell(Vector2i(SIZE.x + 2, SIZE.y + 2))
	]
	if bought:
		var to_counter: Array[Vector2] = [counter_point()]
		view.walk_path(to_counter)
		await view.arrived
		if not is_instance_valid(view):
			return
		FloatText.spawn(
			_objects, view.position + Vector2(0, -60), "+%s" % UiFormat.money(price), SALE_COLOR
		)
	else:
		view.show_bubble(Worker.Bubble.DEFECT)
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
	# Fabrika ile mağaza arası kaldırım.
	for x in range(-GAP, 0):
		for y in SIZE.y:
			IsoDraw.diamond(self, cell(Vector2i(x, y)), half, SIDEWALK.lightened(0.05))
	# Mağaza zemini.
	for x in SIZE.x:
		for y in SIZE.y:
			var color := FLOOR_LIGHT if (x + y) % 2 == 0 else FLOOR_DARK
			IsoDraw.diamond(self, cell(Vector2i(x, y)), half, color)
	_draw_walls(half)


func _draw_walls(half: Vector2) -> void:
	var top := cell(Vector2i.ZERO) + Vector2(0, -half.y)
	var right_end := cell(Vector2i(SIZE.x - 1, 0)) + Vector2(half.x, 0)
	var left_end := cell(Vector2i(0, SIZE.y - 1)) + Vector2(-half.x, 0)
	var up := Vector2(0, -WALL_HEIGHT)
	# Sol arka duvar: yan kapının olduğu yerde boşluk.
	var door_a := top.lerp(left_end, 2.0 / SIZE.y)
	var door_b := top.lerp(left_end, 3.0 / SIZE.y)
	for segment in [[top, door_a], [door_b, left_end]]:
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		draw_colored_polygon(PackedVector2Array([a, b, b + up, a + up]), WALL_LEFT)
		draw_line(a + up, b + up, WALL_CAP, 3.0)
	draw_colored_polygon(PackedVector2Array([top, right_end, right_end + up, top + up]), WALL_RIGHT)
	draw_line(top + up, right_end + up, WALL_CAP, 3.0)
	# Tabela ve tente sağ arka duvarda.
	var sign_a := top.lerp(right_end, 0.18) + up * 0.95
	var sign_b := top.lerp(right_end, 0.82) + up * 0.95
	var sign_h := Vector2(0, -26)
	draw_colored_polygon(
		PackedVector2Array([sign_a, sign_b, sign_b + sign_h, sign_a + sign_h]), SIGN_COLOR
	)
	var along := (sign_b - sign_a).normalized()
	draw_set_transform_matrix(Transform2D(along, Vector2.DOWN, sign_a + sign_h * 0.2))
	draw_string(
		ThemeDB.fallback_font,
		Vector2(14, 0),
		"MAĞAZA",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		18,
		Color.WHITE
	)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var stripes := 8
	for i in stripes:
		var a := top.lerp(right_end, i / float(stripes)) + up * 0.55
		var b := top.lerp(right_end, (i + 1) / float(stripes)) + up * 0.55
		var drop := Vector2(10, 10)
		draw_colored_polygon(
			PackedVector2Array([a, b, b + drop, a + drop]), AWNING_A if i % 2 == 0 else AWNING_B
		)
