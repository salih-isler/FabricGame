class_name Worker
extends Node2D
## Bir işçinin görüntüsü: kodla çizilen karakter, adı ve duruma göre animasyon.
## Konumu ayaklarının bastığı noktadır. Hedefe yürüyerek gider.

## Yürüyüş bitti (walk_to ya da walk_path hedefine varıldı).
signal arrived

enum State { IDLE, WALKING, WORKING, BREAK }
enum Bubble { NONE, DEFECT, FIXED }

const BODY_HEIGHT := 46.0
const WALK_SPEED := 150.0
## Kalkışta hızlanma (piksel/sn²) ve varışta yavaşlama mesafesi.
const WALK_ACCELERATION := 520.0
const ARRIVE_DISTANCE := 40.0
## Pozlar arası geçiş hızı (büyüdükçe daha çabuk).
const POSE_BLEND := 10.0
const SHADOW_COLOR := Color(0, 0, 0, 0.25)
const PANTS_COLOR := Color(0.2, 0.22, 0.28)
const SHOE_COLOR := Color(0.12, 0.1, 0.09)
const SELECT_COLOR := Color(1.0, 0.85, 0.3, 0.95)
## Dokunma algılama yarıçapı (dünya pikseli), gövde ortasından.
const TAP_RADIUS := 26.0
const TIRED_THRESHOLD := 0.6
## Baloncuğun ekranda kalma süresi (gerçek saniye).
const BUBBLE_SECONDS := 1.6
const DEFECT_BUBBLE_COLOR := Color(0.85, 0.2, 0.15)
const FIXED_BUBBLE_COLOR := Color(0.25, 0.7, 0.3)
const SWEAT_COLOR := Color(0.55, 0.8, 1.0)
const CUP_COLOR := Color(0.95, 0.95, 0.92)
const TEA_COLOR := Color(0.6, 0.25, 0.1)
const CARRY_BOX_COLOR := Color(0.78, 0.6, 0.38)

var worker_id: StringName
var state: State = State.IDLE
var selected := false:
	set(value):
		selected = value
		queue_redraw()
var working := false
var on_break := false
## 0–1; 0.6 üstünde ter damlası görünür.
var fatigue := 0.0
## 0–100; ağız ifadesini belirler (görev 2.1: moral davranıştan anlaşılır).
var morale := 50.0
var facing := 1.0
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
var _shirt := Color.GRAY
var _hair := Color.BLACK
var _skin := Color.TAN
var _time := 0.0
var _bubble_left := 0.0
var _target := Vector2.ZERO
## Yürünecek ara noktalar; sonuncusu hedeftir.
var _waypoints: Array[Vector2] = []
## Varınca dönülecek yön (bakılacak nokta verildiyse).
var _arrive_facing := 0.0
var _speed := 0.0
## Zamanlı yürüyüşte varışa kalan saniye (1× hızda); 0 ise normal yürüyüş.
var _timed_left := 0.0
## Çizimde kullanılan, hedef poza doğru yumuşakça kayan değerler.
var _pose_bob := 0.0
var _pose_leg := 0.0
var _pose_arm := 0.2
var _moving := false

@onready var _name_label: Label = $NameLabel


func setup(definition: WorkerDef, start_position: Vector2) -> void:
	worker_id = definition.id
	name = String(definition.id).to_pascal_case()
	_shirt = definition.shirt_color
	_hair = definition.hair_color
	_skin = definition.skin_color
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
	if look_at_point != Vector2.INF:
		_arrive_facing = 1.0 if look_at_point.x >= target.x else -1.0
	if _moving:
		_face_towards(_waypoints[0])
	elif _arrive_facing != 0.0:
		facing = _arrive_facing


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


## Verilen noktalardan sırayla geçerek yürür (yol bulma kullanılmaz; atölye dışı için).
func walk_path(points: Array[Vector2], look_at_point: Vector2 = Vector2.INF) -> void:
	if points.is_empty():
		return
	_timed_left = 0.0
	_waypoints.assign(points)
	_target = points[-1]
	_moving = true
	_arrive_facing = 0.0
	if look_at_point != Vector2.INF:
		_arrive_facing = 1.0 if look_at_point.x >= _target.x else -1.0
	_face_towards(_waypoints[0])


func set_working(value: bool) -> void:
	working = value


func set_condition(p_fatigue: float, p_morale: float, p_on_break: bool) -> void:
	fatigue = p_fatigue
	morale = p_morale
	on_break = p_on_break


## Başın üstünde kısa süreli baloncuk: hata (kırmızı !) ya da düzeltme (yeşil tik).
func show_bubble(kind: Bubble) -> void:
	bubble = kind
	_bubble_left = BUBBLE_SECONDS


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
	var center := global_position + Vector2(0, -BODY_HEIGHT / 2.0) * global_scale.y
	return world_point.distance_to(center) <= TAP_RADIUS * global_scale.y


func _process(delta: float) -> void:
	_time += delta
	if _bubble_left > 0.0:
		_bubble_left -= delta
		if _bubble_left <= 0.0:
			bubble = Bubble.NONE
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
	queue_redraw()


func _draw() -> void:
	var target_bob := 0.0
	var target_leg := 0.0
	var target_arm := 0.2
	match state:
		State.WALKING:
			target_bob = absf(sin(_time * 12.0)) * 2.0
			target_leg = sin(_time * 12.0) * 4.0
			target_arm = sin(_time * 12.0) * 0.6
		State.WORKING:
			target_arm = -0.9 + sin(_time * 9.0) * 0.5
		State.IDLE:
			target_bob = sin(_time * 2.0) * 0.6
		State.BREAK:
			target_arm = -1.6
	var blend := 1.0 - exp(-POSE_BLEND * get_process_delta_time())
	_pose_bob = lerpf(_pose_bob, target_bob, blend)
	_pose_leg = lerpf(_pose_leg, target_leg, blend)
	_pose_arm = lerpf(_pose_arm, target_arm, blend)
	var bob := _pose_bob
	var leg_swing := _pose_leg
	var arm_angle := _pose_arm
	if selected:
		var ring := IsoDraw.ellipse_points(Vector2.ZERO, 20.0)
		ring.append(ring[0])
		draw_polyline(ring, SELECT_COLOR, 3.0)
	draw_colored_polygon(IsoDraw.ellipse_points(Vector2.ZERO, 13.0), SHADOW_COLOR)
	var lift := Vector2(0, -bob)
	# Bacaklar.
	_draw_leg(Vector2(-4, 0) + lift, leg_swing)
	_draw_leg(Vector2(4, 0) + lift, -leg_swing)
	# Gövde.
	var torso := Rect2(Vector2(-9, -34) + lift, Vector2(18, 20))
	draw_rect(torso, _shirt)
	draw_rect(Rect2(torso.position + Vector2(0, 16), Vector2(18, 4)), _shirt.darkened(0.25))
	if is_manager:
		var collar := torso.position + Vector2(9, 1)
		draw_colored_polygon(
			PackedVector2Array(
				[
					collar + Vector2(-2, 0),
					collar + Vector2(2, 0),
					collar + Vector2(1.5, 12),
					collar + Vector2(0, 14),
					collar + Vector2(-1.5, 12)
				]
			),
			Color(0.7, 0.12, 0.12)
		)
	# Kollar: biri öne (bakış yönüne) uzanır.
	var shoulder_front := Vector2(7 * facing, -31) + lift
	var shoulder_back := Vector2(-7 * facing, -31) + lift
	if carrying:
		arm_angle = -1.2
	_draw_arm(shoulder_back, -arm_angle * 0.6, _shirt.darkened(0.2))
	_draw_arm(shoulder_front, arm_angle, _shirt.darkened(0.05))
	if carrying:
		var box_center := Vector2(9 * facing, -27) + lift
		IsoDraw.box(self, box_center + Vector2(0, 6), Vector2(9, 4.5), 10.0, CARRY_BOX_COLOR)
	# Baş.
	var head := Vector2(0, -41) + lift
	draw_circle(head, 7.5, _skin)
	draw_circle(head + Vector2(0, -3), 7.0, _hair, true, -1.0, true)
	draw_rect(Rect2(head + Vector2(-7.5, -3), Vector2(15, 3)), _skin)
	draw_circle(head + Vector2(3.0 * facing, 0.5), 1.1, Color(0.1, 0.08, 0.06))
	_draw_mouth(head)
	if fatigue >= TIRED_THRESHOLD and state != State.BREAK:
		var drop := head + Vector2(-6.0 * facing, -2.0 + fmod(_time * 6.0, 5.0))
		draw_circle(drop, 1.8, SWEAT_COLOR)
	if bubble != Bubble.NONE:
		_draw_bubble(head + Vector2(0, -16))
	if state == State.BREAK:
		_draw_cup(shoulder_front + Vector2(sin(arm_angle) * facing, cos(arm_angle)) * 13.0)


func _draw_leg(hip: Vector2, swing: float) -> void:
	var foot := hip + Vector2(swing, 0)
	draw_line(hip + Vector2(0, -14), foot + Vector2(0, -2), PANTS_COLOR, 5.0)
	draw_line(foot + Vector2(-2, -1), foot + Vector2(2 + 2 * facing, -1), SHOE_COLOR, 3.0)


func _draw_arm(shoulder: Vector2, angle: float, color: Color) -> void:
	var direction := Vector2(sin(angle) * facing, cos(angle))
	var hand := shoulder + direction * 13.0
	draw_line(shoulder, hand, color, 4.0)
	draw_circle(hand, 2.2, _skin)


## Moral yüksekse gülümser, düşükse asık surat.
func _draw_mouth(head: Vector2) -> void:
	var center := head + Vector2(2.5 * facing, 4.0)
	var curve := clampf((morale - 50.0) / 50.0, -1.0, 1.0) * 1.6
	var points := PackedVector2Array(
		[
			center + Vector2(-2.2, -curve * 0.3),
			center + Vector2(0, curve),
			center + Vector2(2.2, -curve * 0.3)
		]
	)
	draw_polyline(points, Color(0.35, 0.15, 0.1), 1.0)


func _draw_cup(hand: Vector2) -> void:
	draw_rect(Rect2(hand + Vector2(-2.5, -6), Vector2(5, 6)), CUP_COLOR)
	draw_rect(Rect2(hand + Vector2(-2, -5.5), Vector2(4, 2)), TEA_COLOR)
	for i in 2:
		var steam := hand + Vector2(-1 + i * 2.5, -9 - fmod(_time * 8.0 + i * 3.0, 6.0))
		draw_circle(steam, 1.0, Color(1, 1, 1, 0.6))


func _draw_bubble(anchor: Vector2) -> void:
	var pop := 1.0 + maxf(0.0, _bubble_left - BUBBLE_SECONDS + 0.2) * 2.0
	var radius := 7.0 * pop
	var color := DEFECT_BUBBLE_COLOR if bubble == Bubble.DEFECT else FIXED_BUBBLE_COLOR
	draw_circle(anchor, radius, color)
	if bubble == Bubble.DEFECT:
		draw_line(anchor + Vector2(0, -4) * pop, anchor + Vector2(0, 1) * pop, Color.WHITE, 2.0)
		draw_circle(anchor + Vector2(0, 3.5) * pop, 1.1 * pop, Color.WHITE)
	else:
		var tick := PackedVector2Array(
			[
				anchor + Vector2(-3.5, 0) * pop,
				anchor + Vector2(-1, 2.5) * pop,
				anchor + Vector2(3.5, -2.5) * pop
			]
		)
		draw_polyline(tick, Color.WHITE, 2.0)
