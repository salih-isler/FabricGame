extends GutTest
## Kamera dokunma takibinin, arayüzün yuttuğu olaylardan sonra bozulmadığını doğrular.

var _camera: WorkshopCamera


func before_each() -> void:
	_camera = WorkshopCamera.new()
	add_child_autofree(_camera)
	_camera.set_bounds(Rect2(-1000, -1000, 2000, 2000))


func _touch(index: int, pressed: bool, position: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = position
	_camera._unhandled_input(event)


func _drag(index: int, position: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	event.relative = relative
	_camera._unhandled_input(event)


func test_single_finger_drag_pans() -> void:
	_touch(0, true, Vector2(100, 100))
	_drag(0, Vector2(120, 100), Vector2(20, 0))
	assert_eq(_camera.position, Vector2(-20, 0))


func test_lost_release_does_not_break_panning() -> void:
	# İkinci parmağın bırakılması arayüzde yutuldu: kamerada kayıt kaldı.
	_touch(0, true, Vector2(100, 100))
	_touch(1, true, Vector2(200, 100))
	_touch(0, false, Vector2(100, 100))
	# Yeni tek parmak dokunuşu temiz başlamalı ve kaydırma çalışmalı.
	_touch(0, true, Vector2(100, 100))
	_drag(0, Vector2(130, 100), Vector2(30, 0))
	assert_eq(_camera.position, Vector2(-30, 0))


func test_pinch_zooms_in() -> void:
	_touch(0, true, Vector2(100, 300))
	_touch(1, true, Vector2(300, 300))
	_drag(1, Vector2(500, 300), Vector2(200, 0))
	assert_gt(_camera.zoom.x, 1.0)
