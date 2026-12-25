class_name CargoTruck
extends Node2D
## Kargo kamyonu: yoldan geri geri gelip fabrikanın yükleme rampasına yanaşır, siparişlerin
## kolileri yüklenince gider. Konumu kasanın arka kapısının yerdeki noktasıdır.
## Kamyon izometrik y ekseni boyunca durur (arkası fabrikaya, kabini yola bakar).

signal docked
signal left

const DRIVE_SECONDS := 2.4
const BOX_HEIGHT := 72.0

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


func _draw() -> void:
	SpriteBank.draw(self, "truck", Vector2.ZERO)
