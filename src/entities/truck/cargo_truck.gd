class_name CargoTruck
extends Node2D
## Kargo kamyonu: yoldan geri geri gelip fabrikanın yükleme rampasına yanaşır, siparişlerin
## kolileri yüklenince gider. Kodla çizilir; konumu kasanın arka kapısının yerdeki noktasıdır.
## Kamyon izometrik y ekseni boyunca durur (arkası fabrikaya, kabini yola bakar).

signal docked
signal left

const DRIVE_SECONDS := 2.4
const BODY_COLOR := Color(0.93, 0.93, 0.9)
const STRIPE_COLOR := Color(0.75, 0.22, 0.18)
const CAB_COLOR := Color(0.2, 0.38, 0.6)
const WINDOW_COLOR := Color(0.6, 0.78, 0.9)
const WHEEL_COLOR := Color(0.1, 0.1, 0.1)
const SHADOW_COLOR := Color(0, 0, 0, 0.25)
## Boyutlar: hücre birimi (x, y) ve piksel yükseklik (z).
const HALF_WIDTH := 0.42
const BOX_LENGTH := 1.9
const CAB_LENGTH := 0.8
const BOX_HEIGHT := 62.0
const CAB_HEIGHT := 46.0
const CHASSIS_HEIGHT := 12.0

var tile_size := Vector2(128, 64)
var dock_point := Vector2.ZERO
var road_point := Vector2.ZERO
var is_docked := false
var _tween: Tween


func _ready() -> void:
	visible = false


## Yoldan geri geri gelip rampaya yanaşır.
func arrive() -> void:
	if is_docked or (_tween != null and _tween.is_running()):
		return
	visible = true
	position = road_point
	modulate.a = 0.0
	_kill()
	_tween = create_tween()
	# Ana yolda belirir, geri geri rampaya yanaşır.
	_tween.tween_property(self, "modulate:a", 1.0, 0.4)
	(
		_tween
		. tween_property(self, "position", dock_point, DRIVE_SECONDS)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)
	_tween.tween_callback(_on_docked)


## Rampadan ayrılıp yola gider ve kaybolur.
func depart(delay: float = 0.0) -> void:
	if not visible:
		return
	_kill()
	is_docked = false
	_tween = create_tween()
	_tween.tween_interval(delay)
	(
		_tween
		. tween_property(self, "position", road_point, DRIVE_SECONDS)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN)
	)
	_tween.tween_property(self, "modulate:a", 0.0, 0.4)
	_tween.tween_callback(_on_left)


## Kolilerin uçacağı nokta: arka kapının ortası.
func load_point() -> Vector2:
	return position + Vector2(0, -BOX_HEIGHT * 0.6)


func _on_docked() -> void:
	is_docked = true
	docked.emit()


func _on_left() -> void:
	visible = false
	left.emit()


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


## (x, y) hücre birimi, z piksel yükseklik → yerel çizim noktası.
func _iso(x: float, y: float, z: float = 0.0) -> Vector2:
	var half := tile_size / 2.0
	return Vector2((x - y) * half.x, (x + y) * half.y - z)


func _draw() -> void:
	var w := HALF_WIDTH
	var box_end := BOX_LENGTH
	var cab_end := BOX_LENGTH + CAB_LENGTH
	# Gölge.
	draw_colored_polygon(
		PackedVector2Array([_iso(-w, 0), _iso(w, 0), _iso(w, cab_end), _iso(-w, cab_end)]),
		SHADOW_COLOR
	)
	# Tekerlekler.
	for y in [0.35, box_end - 0.35, cab_end - 0.3]:
		for x in [-w, w]:
			draw_circle(_iso(x, y, 6.0), 7.0, WHEEL_COLOR)
	# Şasi.
	_cuboid(-w, w, 0.0, cab_end, CHASSIS_HEIGHT * 0.4, CHASSIS_HEIGHT, Color(0.2, 0.2, 0.22))
	# Kabin (yol tarafı) ve camı.
	_cuboid(-w, w, box_end + 0.05, cab_end, CHASSIS_HEIGHT, CAB_HEIGHT, CAB_COLOR)
	var glass_a := _iso(w, box_end + 0.25, CAB_HEIGHT - 6.0)
	var glass_b := _iso(w, cab_end - 0.1, CAB_HEIGHT - 6.0)
	var glass_c := _iso(w, cab_end - 0.1, CAB_HEIGHT - 22.0)
	var glass_d := _iso(w, box_end + 0.25, CAB_HEIGHT - 22.0)
	draw_colored_polygon(PackedVector2Array([glass_a, glass_b, glass_c, glass_d]), WINDOW_COLOR)
	# Kasa.
	_cuboid(-w, w, 0.0, box_end, CHASSIS_HEIGHT, BOX_HEIGHT, BODY_COLOR)
	# Kasanın yan yüzünde şerit.
	var s0 := _iso(w, 0.15, BOX_HEIGHT * 0.55)
	var s1 := _iso(w, box_end - 0.15, BOX_HEIGHT * 0.55)
	var s2 := _iso(w, box_end - 0.15, BOX_HEIGHT * 0.42)
	var s3 := _iso(w, 0.15, BOX_HEIGHT * 0.42)
	draw_colored_polygon(PackedVector2Array([s0, s1, s2, s3]), STRIPE_COLOR)
	# Arka kapı çizgisi (fabrikaya bakan yüz görünmez; üst kenarda kapı menteşesi).
	draw_line(_iso(-w, 0.0, BOX_HEIGHT), _iso(w, 0.0, BOX_HEIGHT), BODY_COLOR.darkened(0.4), 2.0)


## Eksenlere hizalı kutu: görünen üç yüz (üst, +x yanı, +y yanı) çizilir.
func _cuboid(
	x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, color: Color
) -> void:
	# +y yüzü (sol ön).
	draw_colored_polygon(
		PackedVector2Array(
			[_iso(x0, y1, z0), _iso(x1, y1, z0), _iso(x1, y1, z1), _iso(x0, y1, z1)]
		),
		color.darkened(0.2)
	)
	# +x yüzü (sağ ön).
	draw_colored_polygon(
		PackedVector2Array(
			[_iso(x1, y0, z0), _iso(x1, y1, z0), _iso(x1, y1, z1), _iso(x1, y0, z1)]
		),
		color.darkened(0.38)
	)
	# Üst yüz.
	draw_colored_polygon(
		PackedVector2Array(
			[_iso(x0, y0, z1), _iso(x1, y0, z1), _iso(x1, y1, z1), _iso(x0, y1, z1)]
		),
		color
	)
