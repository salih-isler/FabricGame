class_name Worker
extends Node2D
## Bir işçinin görüntüsü: karakter kareleri, adı ve duruma göre animasyon.
## Konumu ayaklarının bastığı noktadır. Hedefe yürüyerek gider.

## Yürüyüş bitti (walk_to ya da walk_path hedefine varıldı).
signal arrived

enum State { IDLE, WALKING, WORKING, BREAK }
enum Bubble { NONE, DEFECT, FIXED }

const BODY_HEIGHT := 52.0
const WALK_SPEED := 150.0
## Kalkışta hızlanma (piksel/sn²) ve varışta yavaşlama mesafesi.
const WALK_ACCELERATION := 520.0
const ARRIVE_DISTANCE := 40.0
const SHADOW_COLOR := Color(0, 0, 0, 0.11)
const SELECT_COLOR := Color(1.0, 0.85, 0.3, 0.95)
## Dokunma algılama yarıçapı (dünya pikseli), gövde ortasından.
const TAP_RADIUS := 26.0
const TIRED_THRESHOLD := 0.6
## Baloncuğun ekranda kalma süresi (gerçek saniye).
const BUBBLE_SECONDS := 1.6
## Seçilemeyen kişiye (yönetici, taşıyıcı) dokununca adının görünme süresi.
const NAME_SECONDS := 2.5
const DEFECT_BUBBLE_COLOR := Color(0.85, 0.2, 0.15)
const FIXED_BUBBLE_COLOR := Color(0.25, 0.7, 0.3)
const SWEAT_COLOR := Color(0.55, 0.8, 1.0)
const CUP_COLOR := Color(0.95, 0.95, 0.92)
const TEA_COLOR := Color(0.6, 0.25, 0.1)
const TIE_COLOR := Color(0.7, 0.12, 0.12)
const GLOOM_COLOR := Color(0.42, 0.45, 0.5, 0.85)
const LOW_MORALE := 35.0
const HEAD := Vector2(0, -47)
const FRAME_IDLE := 0
const FRAME_WALK := 1
const FRAME_WORK := 9
const FRAME_CARRY := 13
const FRAME_BREAK := 21
const FRAME_CARRY_STAND := 22
const WALK_FPS := 12.0
const WORK_FPS := 6.0
const SHEET := preload("res://assets/art/sprites/worker.png")
const SHEET_MASK := preload("res://assets/art/sprites/worker_mask.png")
const SHEET_FRAMES := Vector2i(23, 2)
## Tezgah başındaki hareketler: her satır bir makine (tools/art/station_models.gd sırası).
const WORK_SHEET := preload("res://assets/art/sprites/worker_work.png")
const WORK_SHEET_MASK := preload("res://assets/art/sprites/worker_work_mask.png")
const WORK_ROWS: Array[StringName] = [
	&"saw",
	&"sander",
	&"assembly",
	&"paint_booth",
	&"panel_saw",
	&"edge_bander",
	&"upholstery",
	&"cnc",
]
const WORK_COLUMNS := 16
const BODY_OFFSET := Vector2(-24, -68)
const WORK_BODY_OFFSET := Vector2(-36, -74)
## Çalışırken makine boyunca yer değiştirme hızı (piksel/sn).
const SHIFT_SPEED := 45.0

var worker_id: StringName
var state: State = State.IDLE
var selected := false:
	set(value):
		selected = value
		_name_left = 0.0
		_name_label.visible = value
		queue_redraw()
var working := false
## Gün içinde duraklatıldı: tezgah başındaki hareket olduğu karede donar.
var frozen := false
var on_break := false
## 0–1; 0.6 üstünde ter damlası görünür.
var fatigue := 0.0
## 0–100; ağız ifadesini belirler (görev 2.1: moral davranıştan anlaşılır).
var morale := 50.0
var facing := 1.0
## Arkası oyuncuya dönük (ekranda yukarı bakıyor).
var away := false
var bubble: Bubble = Bubble.NONE
## Yönetici: kravatlı çizilir, tezgahlar arasında dolaşır.
var is_manager := false
## Elinde koli taşıyor (mağaza taşıyıcısı).
var carrying := false
## Taşıdığı ürünün görünümü: [ürün, biçim, renk]; boşsa koli çizilir.
var carried_look: Array = []
## Zamanlı yürüyüşün hızı oyun hızına uyar: 0 duraklatılmış, 1×, 2×, 4×.
var time_scale := 1.0
var patrol_points: Array[Vector2] = []
## Verilirse (from, to) -> Array[Vector2] ara noktaları verir: makinelerin etrafından dolaşılır.
var router: Callable
var _patrol_wait := 0.0
var _time := 0.0
var _bubble_left := 0.0
var _name_left := 0.0
var _target := Vector2.ZERO
## Yürünecek ara noktalar; sonuncusu hedeftir.
var _waypoints: Array[Vector2] = []
## Varınca dönülecek yön (bakılacak nokta verildiyse).
var _arrive_facing := 0.0
var _arrive_away := false
var _speed := 0.0
## Zamanlı yürüyüşte varışa kalan saniye (1× hızda); 0 ise normal yürüyüş.
var _timed_left := 0.0
var _moving := false
## Başında çalıştığı tezgah; hareketi ve makine boyunca yeri ondan gelir.
var _station: Station
## Tezgahtaki yeri ve iki kişi çalışırkenki hareketi (-1: tek başına).
var _slot := 0
var _role := -1
var _shift := Vector2.ZERO
var _shifting := false

@onready var _name_label: Label = $NameLabel
@onready var _body: Sprite2D = $Body
@onready var _overlay: Node2D = $Overlay


func _ready() -> void:
	_overlay.draw.connect(_draw_overlay)


func setup(definition: WorkerDef, start_position: Vector2) -> void:
	worker_id = definition.id
	name = String(definition.id).to_pascal_case()
	var tint: ShaderMaterial = _body.material
	tint.set_shader_parameter("shirt", definition.shirt_color)
	tint.set_shader_parameter("hair", definition.hair_color)
	tint.set_shader_parameter("skin", definition.skin_color)
	_name_label.text = definition.display_name
	position = start_position
	_target = start_position
	# Aynı anda başlamasınlar diye animasyon zamanı işçiye göre kaydırılır.
	_time = float(hash(definition.id) % 1000) / 100.0


## Hedef noktaya yürür. Vardığında working bayrağına göre çalışır ya da bekler.
func walk_to(target: Vector2, look_at_point: Vector2 = Vector2.INF) -> void:
	_timed_left = 0.0
	_target = target
	_moving = position.distance_to(target) > 1.0
	_waypoints.clear()
	if _moving and router.is_valid():
		_waypoints.assign(router.call(position, target))
	if _waypoints.is_empty():
		_waypoints.append(target)
	_arrive_facing = 0.0
	_arrive_away = false
	if look_at_point != Vector2.INF:
		_arrive_facing = 1.0 if look_at_point.x >= target.x else -1.0
		_arrive_away = look_at_point.y < target.y
	if _moving:
		_face_towards(_waypoints[0])
	elif _arrive_facing != 0.0:
		facing = _arrive_facing
		away = _arrive_away


## Hedefe tam verilen sürede varır (1× hızda saniye): ürün taşıyan işçi, oyun saatinin hesapladığı
## anda yerine ulaşsın. Oyun duraklarsa durur.
func walk_timed(target: Vector2, seconds: float, look_at_point: Vector2 = Vector2.INF) -> void:
	walk_to(target, look_at_point)
	if _moving:
		_timed_left = maxf(seconds, 0.05)


## Elindeki ürün; null ise elleri boşalır.
func carry_job(job: ProductionJob) -> void:
	carrying = job != null
	carried_look = []
	if job != null:
		var look := ProductShapes.look_after_step(job)
		var color: Color = ProductItem.DEFECT_COLOR if job.is_defective() else look[1]
		carried_look = [job.product.id, look[0], color]


func _step_timed(delta: float) -> void:
	var elapsed := delta * time_scale
	if elapsed <= 0.0:
		return
	var share := clampf(elapsed / _timed_left, 0.0, 1.0)
	_timed_left = maxf(_timed_left - elapsed, 0.0001)
	_travel(_remaining_distance() * share + (1.0 if share >= 1.0 else 0.0))


## Ara noktalar boyunca yürür: yavaş kalkış, yolda sabit hız, yalnız son noktaya yaklaşırken
## yavaşlama (köşelerde durmaz).
func _step_along_path(delta: float) -> void:
	var remaining := _remaining_distance()
	var arrive_speed := WALK_SPEED * clampf(remaining / ARRIVE_DISTANCE, 0.25, 1.0)
	_speed = minf(_speed + WALK_ACCELERATION * delta, arrive_speed)
	_travel(_speed * delta)


func _travel(travel: float) -> void:
	while travel > 0.0 and not _waypoints.is_empty():
		var next := _waypoints[0]
		var gap := position.distance_to(next)
		if gap > travel:
			position = position.move_toward(next, travel)
			break
		position = next
		travel -= gap
		_waypoints.pop_front()
		if not _waypoints.is_empty():
			_face_towards(_waypoints[0])
	if _waypoints.is_empty():
		position = _target
		_moving = false
		_speed = 0.0
		_timed_left = 0.0
		away = _arrive_away
		if _arrive_facing != 0.0:
			facing = _arrive_facing
		arrived.emit()


func _remaining_distance() -> float:
	var total := 0.0
	var from := position
	for point in _waypoints:
		total += from.distance_to(point)
		from = point
	return total


func _face_towards(point: Vector2) -> void:
	if absf(point.x - position.x) > 0.5:
		facing = 1.0 if point.x >= position.x else -1.0
	if absf(point.y - position.y) > 0.5:
		away = point.y < position.y


## Verilen noktalardan sırayla geçerek yürür (yol bulma kullanılmaz; atölye dışı için).
func walk_path(points: Array[Vector2], look_at_point: Vector2 = Vector2.INF) -> void:
	if points.is_empty():
		return
	_timed_left = 0.0
	_waypoints.assign(points)
	_target = points[-1]
	_moving = true
	_arrive_facing = 0.0
	_arrive_away = false
	if look_at_point != Vector2.INF:
		_arrive_facing = 1.0 if look_at_point.x >= _target.x else -1.0
		_arrive_away = look_at_point.y < _target.y
	_face_towards(_waypoints[0])


## Tezgah verilirse o makinenin çalışma hareketleri oynar.
func set_working(value: bool, station: Station = null, slot: int = 0, role: int = -1) -> void:
	working = value
	if value:
		_station = station
		_slot = slot
		_role = role


func set_condition(p_fatigue: float, p_morale: float, p_on_break: bool) -> void:
	fatigue = p_fatigue
	morale = p_morale
	on_break = p_on_break


## Başın üstünde kısa süreli baloncuk: hata (kırmızı !) ya da düzeltme (yeşil tik).
func show_bubble(kind: Bubble) -> void:
	bubble = kind
	_bubble_left = BUBBLE_SECONDS


## Adı kısa süre gösterir; seçili çalışanın adı zaten görünür.
func show_name() -> void:
	_name_left = NAME_SECONDS
	_name_label.show()


## Yeni gelen yavaşça belirir.
func fade_in() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)


## Ayrılan yavaşça kaybolur ve silinir.
func fade_out() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)


func is_moving() -> bool:
	return _moving


## Dünya noktası karaktere dokunuyor mu?
func hit_test(world_point: Vector2) -> bool:
	var center := global_position + _shift + Vector2(0, -BODY_HEIGHT / 2.0) * global_scale.y
	return world_point.distance_to(center) <= TAP_RADIUS * global_scale.y


func _process(delta: float) -> void:
	_time += delta
	if _bubble_left > 0.0:
		_bubble_left -= delta
		if _bubble_left <= 0.0:
			bubble = Bubble.NONE
	if _name_left > 0.0:
		_name_left -= delta
		if _name_left <= 0.0:
			_name_label.visible = selected
	if _moving and _timed_left > 0.0:
		_step_timed(delta)
	elif _moving:
		_step_along_path(delta)
	if is_manager and not _moving and not patrol_points.is_empty():
		_patrol_wait -= delta
		if _patrol_wait <= 0.0:
			_patrol_wait = randf_range(3.0, 7.0)
			walk_to(patrol_points[randi() % patrol_points.size()])
	if _moving and _timed_left > 0.0 and time_scale <= 0.0:
		state = State.IDLE
	elif _moving:
		state = State.WALKING
	elif on_break:
		state = State.BREAK
	elif working:
		state = State.WORKING
	else:
		state = State.IDLE
	_update_shift(delta)
	_update_body()
	queue_redraw()
	_overlay.queue_redraw()


## Tezgah başında makine boyunca adım atar; işi bitince asıl yerine döner.
func _update_shift(delta: float) -> void:
	if frozen and not _moving:
		return
	var target := Vector2.ZERO
	if state == State.WORKING and is_instance_valid(_station):
		target = _station.worker_shift(_role, _slot)
	var before := _shift
	_shift = _shift.move_toward(target, SHIFT_SPEED * maxf(time_scale, 1.0) * delta)
	_shifting = state == State.WORKING and not _shift.is_equal_approx(before)
	if _shifting:
		facing = 1.0 if _shift.x > before.x else -1.0
		away = _shift.y < before.y
	elif state == State.WORKING and is_instance_valid(_station):
		facing = 1.0
		away = true
	_overlay.position = _shift / scale


## Yerdeki gölge, seçim halkası ve (arkası dönükken) elindeki ürün gövdenin altında kalır.
func _draw() -> void:
	draw_set_transform(_shift / scale)
	if selected:
		var ring := IsoDraw.ellipse_points(Vector2.ZERO, 20.0)
		ring.append(ring[0])
		draw_polyline(ring, SELECT_COLOR, 3.0)
	for i in 3:
		draw_colored_polygon(IsoDraw.ellipse_points(Vector2(2, 0), 13.0 - i * 3.0), SHADOW_COLOR)
	if carrying and away:
		_draw_carried(self, Vector2(15.0 * facing, -24))


## Gövdenin önündekiler: elindeki ürün, ter, moral bulutu, çay ve baloncuk.
func _draw_overlay() -> void:
	if is_manager and not away:
		var collar := Vector2(5.0 * facing, -37)
		_overlay.draw_line(collar, collar + Vector2(0.8 * facing, 8), TIE_COLOR, 2.2)
	if carrying and not away:
		_draw_carried(_overlay, Vector2(15.0 * facing, -16))
	if fatigue >= TIRED_THRESHOLD and state != State.BREAK:
		var drop := HEAD + Vector2(-7.0 * facing, -2.0 + fmod(_time * 6.0, 5.0))
		_overlay.draw_circle(drop, 1.8, SWEAT_COLOR)
	if bubble != Bubble.NONE:
		_draw_bubble(HEAD + Vector2(0, -16))
	elif morale < LOW_MORALE:
		_draw_gloom(HEAD + Vector2(0, -15))
	if state == State.BREAK:
		_draw_cup(Vector2(7.0 * facing, -34))


func _draw_carried(canvas: CanvasItem, at: Vector2) -> void:
	if carried_look.is_empty():
		SpriteBank.draw(canvas, "prop_carton", at)
	else:
		ProductShapes.draw(canvas, at, carried_look[0], carried_look[1], carried_look[2])


## Morali düşük çalışanın başında küçük gri bulut (değer yazılmaz, davranıştan anlaşılır).
func _draw_gloom(at: Vector2) -> void:
	var sway := at + Vector2(sin(_time * 1.5) * 1.5, 0)
	for puff in [Vector3(-5, 1, 4), Vector3(0, -2, 5), Vector3(5, 1, 4)]:
		_overlay.draw_circle(sway + Vector2(puff.x, puff.y), puff.z, GLOOM_COLOR)


## Duruma göre çalışan karesi. Kare sırası: duruş, 8 yürüyüş, 4 çalışma, 8 taşıma, mola, taşıyarak
## duruş (tools/art/worker_model.gd).
func _update_body() -> void:
	if frozen and not _moving and not on_break:
		return
	var at_station := state == State.WORKING and is_instance_valid(_station) and not _shifting
	_use_sheet(at_station)
	if at_station:
		_body.frame_coords = Vector2i(_station.work.frame(_role), WORK_ROWS.find(_station.visual))
		_body.flip_h = true
		return
	var frame := FRAME_CARRY_STAND if carrying else FRAME_IDLE
	match state:
		State.WALKING:
			var first := FRAME_CARRY if carrying else FRAME_WALK
			frame = first + int(_time * WALK_FPS * maxf(time_scale, 1.0)) % 8
		State.WORKING when _shifting:
			frame = FRAME_WALK + int(_time * WALK_FPS) % 8
		State.WORKING:
			frame = FRAME_WORK + int(_time * WORK_FPS) % 4
		State.BREAK:
			frame = FRAME_BREAK
	_body.frame_coords = Vector2i(frame, 1 if away else 0)
	_body.flip_h = facing > 0.0


func _use_sheet(at_station: bool) -> void:
	_body.position = (WORK_BODY_OFFSET if at_station else BODY_OFFSET) + _shift / scale
	var sheet: Texture2D = WORK_SHEET if at_station else SHEET
	if _body.texture == sheet:
		return
	# Kare sayısı değişirken eski kare numarası sınır dışında kalmasın.
	_body.frame = 0
	_body.texture = sheet
	_body.hframes = WORK_COLUMNS if at_station else SHEET_FRAMES.x
	_body.vframes = WORK_ROWS.size() if at_station else SHEET_FRAMES.y
	var tint: ShaderMaterial = _body.material
	tint.set_shader_parameter("mask", WORK_SHEET_MASK if at_station else SHEET_MASK)


func _draw_cup(hand: Vector2) -> void:
	_overlay.draw_rect(Rect2(hand + Vector2(-2.5, -6), Vector2(5, 6)), CUP_COLOR)
	_overlay.draw_rect(Rect2(hand + Vector2(-2, -5.5), Vector2(4, 2)), TEA_COLOR)
	for i in 2:
		var steam := hand + Vector2(-1 + i * 2.5, -9 - fmod(_time * 8.0 + i * 3.0, 6.0))
		_overlay.draw_circle(steam, 1.0, Color(1, 1, 1, 0.6))


func _draw_bubble(anchor: Vector2) -> void:
	var pop := 1.0 + maxf(0.0, _bubble_left - BUBBLE_SECONDS + 0.2) * 2.0
	var radius := 7.0 * pop
	var color := DEFECT_BUBBLE_COLOR if bubble == Bubble.DEFECT else FIXED_BUBBLE_COLOR
	_overlay.draw_circle(anchor, radius, color)
	if bubble == Bubble.DEFECT:
		_overlay.draw_line(
			anchor + Vector2(0, -4) * pop, anchor + Vector2(0, 1) * pop, Color.WHITE, 2.0
		)
		_overlay.draw_circle(anchor + Vector2(0, 3.5) * pop, 1.1 * pop, Color.WHITE)
	else:
		var tick := PackedVector2Array(
			[
				anchor + Vector2(-3.5, 0) * pop,
				anchor + Vector2(-1, 2.5) * pop,
				anchor + Vector2(3.5, -2.5) * pop
			]
		)
		_overlay.draw_polyline(tick, Color.WHITE, 2.0)
