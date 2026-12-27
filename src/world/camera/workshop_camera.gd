class_name WorkshopCamera
extends Camera2D
## Atölye kamerası: tek parmak (veya fare) ile kaydırma, iki parmak, tekerlek veya
## dokunmatik yüzey hareketiyle yakınlaştırma. Fare ile dokunma taklidi açık olduğundan
## kaydırma yalnız dokunma olaylarından okunur; fare sürüklemesi ayrıca işlenmez.

## Yumuşatma katsayıları (büyüdükçe daha çabuk oturur).
const ZOOM_SMOOTHING := 12.0
const FLING_DAMPING := 5.0
const FLING_MIN_SPEED := 20.0

@export var min_zoom: float = 0.5
@export var max_zoom: float = 2.0
@export var wheel_zoom_step: float = 1.1
## Dokunmatik yüzeyde (touchpad) iki parmakla kaydırma hızı.
@export var pan_gesture_speed: float = 10.0
## Açılışta odaya sığdırırken bırakılan kenar payı oranı.
@export var fit_margin: float = 0.1
## Üst çubuğun kapladığı yükseklik (piksel): oda onun altında kalan alana ortalanır.
@export var top_inset: float = 0.0

var _bounds := Rect2()
var _has_bounds := false
var _touches: Dictionary[int, Vector2] = {}
var _pinch_start_distance := 0.0
var _pinch_start_zoom := 1.0
## Tekerlek yakınlaştırması hedefe yumuşakça yaklaşır.
var _target_zoom := -1.0
var _zoom_anchor := Vector2.ZERO
## Parmak bırakılınca kamera bu hızla kaymaya devam eder ve yavaşlar (atalet).
var _fling_velocity := Vector2.ZERO
var _drag_velocity := Vector2.ZERO


func set_bounds(bounds: Rect2) -> void:
	_bounds = bounds
	_has_bounds = true
	position = CameraMath.clamp_position(position, _bounds)


## Dikdörtgeni ekrana sığdırır ve ortalar. Yakınlaştırma sınırları yine uygulanır.
func fit_to(rect: Rect2) -> void:
	var area := get_viewport_rect().size - Vector2(0, top_inset)
	var target := CameraMath.fit_zoom(rect.size, area, fit_margin)
	var new_zoom := CameraMath.clamp_zoom(target, min_zoom, max_zoom)
	zoom = Vector2(new_zoom, new_zoom)
	focus_on(rect.get_center() - Vector2(0, top_inset / 2.0 / new_zoom))


func focus_on(world_point: Vector2) -> void:
	position = world_point
	_apply_bounds()


func _process(delta: float) -> void:
	if _target_zoom > 0.0:
		var new_zoom := lerpf(zoom.x, _target_zoom, 1.0 - exp(-ZOOM_SMOOTHING * delta))
		if absf(new_zoom - _target_zoom) < 0.001:
			new_zoom = _target_zoom
			_target_zoom = -1.0
		position = CameraMath.zoom_at(position, _zoom_anchor, zoom.x, new_zoom)
		zoom = Vector2(new_zoom, new_zoom)
		_apply_bounds()
	if _fling_velocity.length() > FLING_MIN_SPEED and _touches.is_empty():
		position -= _fling_velocity * delta / zoom.x
		_fling_velocity *= exp(-FLING_DAMPING * delta)
		_apply_bounds()
	else:
		_fling_velocity = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event)
	elif event is InputEventMagnifyGesture:
		_zoom_to(zoom.x * event.factor, _screen_offset(event.position))
	elif event is InputEventPanGesture:
		position = CameraMath.pan(position, -event.delta * pan_gesture_speed, zoom.x)
		_apply_bounds()


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_fling_velocity = Vector2.ZERO
		_drag_velocity = Vector2.ZERO
		# İlk parmak yeniden basıldıysa, arayüzün yuttuğu eski bırakmalardan kalan kayıtlar silinir.
		if event.index == 0:
			_touches.clear()
		_touches[event.index] = event.position
	else:
		_touches.erase(event.index)
		if _touches.is_empty():
			_fling_velocity = _drag_velocity
	if _touches.size() == 2:
		_pinch_start_distance = _touch_distance()
		_pinch_start_zoom = zoom.x


func _handle_drag(event: InputEventScreenDrag) -> void:
	_touches[event.index] = event.position
	if _touches.size() == 1:
		position = CameraMath.pan(position, event.relative, zoom.x)
		var frame := maxf(get_process_delta_time(), 0.001)
		_drag_velocity = _drag_velocity.lerp(event.relative / frame, 0.5)
		_apply_bounds()
	elif _touches.size() == 2 and _pinch_start_distance > 0.0:
		var factor := _touch_distance() / _pinch_start_distance
		_zoom_to(_pinch_start_zoom * factor, _screen_offset(_touch_center()))
	get_viewport().set_input_as_handled()


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if not event.pressed:
		return
	var base := _target_zoom if _target_zoom > 0.0 else zoom.x
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_smooth_zoom_to(base * wheel_zoom_step, _screen_offset(event.position))
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_smooth_zoom_to(base / wheel_zoom_step, _screen_offset(event.position))


## Tekerlek için: hedef yakınlaştırmaya birkaç karede yumuşakça gider.
func _smooth_zoom_to(target_zoom: float, screen_offset: Vector2) -> void:
	_target_zoom = CameraMath.clamp_zoom(target_zoom, min_zoom, max_zoom)
	_zoom_anchor = screen_offset


func _zoom_to(target_zoom: float, screen_offset: Vector2) -> void:
	var new_zoom := CameraMath.clamp_zoom(target_zoom, min_zoom, max_zoom)
	position = CameraMath.zoom_at(position, screen_offset, zoom.x, new_zoom)
	zoom = Vector2(new_zoom, new_zoom)
	_apply_bounds()


func _apply_bounds() -> void:
	if _has_bounds:
		position = CameraMath.clamp_position(position, _bounds)


func _screen_offset(screen_point: Vector2) -> Vector2:
	return screen_point - get_viewport_rect().size / 2.0


func _touch_distance() -> float:
	var points := _touches.values()
	return (points[0] as Vector2).distance_to(points[1])


func _touch_center() -> Vector2:
	var points := _touches.values()
	return ((points[0] as Vector2) + (points[1] as Vector2)) / 2.0
