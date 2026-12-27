class_name WorldMapView
extends Control
## Gerçek ülke sınırlarıyla dünya haritası: Kayseri yıldızı, pazar ülkeleri ve açık pazarlara
## giden yollar. Bir pazar noktasına ya da ülkesine dokununca market_tapped yayılır.

signal market_tapped(market_id: StringName)

const OCEAN := Color(0.09, 0.17, 0.25)
const LAND := Color(0.29, 0.36, 0.41)
const BORDER := Color(0.12, 0.19, 0.26)
const HOME_LAND := Color(0.62, 0.5, 0.24)
const STAR_COLOR := Color(1.0, 0.82, 0.3)
const OPEN_COLOR := Color(0.24, 0.74, 0.42)
const READY_COLOR := Color(0.27, 0.6, 0.92)
const LOCKED_COLOR := Color(0.55, 0.63, 0.71)
const LABEL_SIZE := 16
const MARKER_RADIUS := 8.0
const TAP_RADIUS := 34.0
const ROUTE_STEPS := 24

var selected: StringName = &"":
	set(value):
		selected = value
		queue_redraw()
var _session: GameSession
var _data: WorldMapData
## Pazar → ülke (haritada pazarın noktası hangi ülkedeyse).
var _countries: Dictionary[StringName, StringName] = {}


func _ready() -> void:
	resized.connect(queue_redraw)


func bind(session: GameSession) -> void:
	_session = session
	_data = WorldMapData.shared()
	_countries.clear()
	for market in session.data.market_list():
		_countries[market.id] = _data.country_at(market.map_position)
	queue_redraw()


## Haritanın denetim içindeki yeri: oran bozulmadan ortalanır.
func map_rect() -> Rect2:
	var fitted := Vector2(size.x, size.x / _data.aspect)
	if fitted.y > size.y:
		fitted = Vector2(size.y * _data.aspect, size.y)
	return Rect2((size - fitted) / 2.0, fitted)


func spot_of(market: MarketDef) -> Vector2:
	var rect := map_rect()
	return rect.position + market.map_position * rect.size


## Dokunulan pazar: önce en yakın nokta, yoksa dokunulan ülkenin pazarı.
func market_at(point: Vector2) -> StringName:
	var best: StringName = &""
	var best_distance := TAP_RADIUS
	for market in _session.data.market_list():
		var distance := spot_of(market).distance_to(point)
		if distance < best_distance:
			best = market.id
			best_distance = distance
	if best != &"":
		return best
	var rect := map_rect()
	var country := _data.country_at((point - rect.position) / rect.size)
	var found: Variant = _countries.find_key(country) if country != &"" else null
	return found if found != null else &""


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var market_id := market_at(click.position)
	if market_id != &"":
		market_tapped.emit(market_id)
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), OCEAN)
	if _session == null:
		return
	var rect := map_rect()
	var to_screen := Transform2D(0.0, rect.size, 0.0, rect.position)
	var home_country := _data.country_at(_data.home)
	for land in _data.lands:
		var points := to_screen * land.points
		draw_colored_polygon(points, _land_color(land.country, home_country))
		points.append(points[0])
		draw_polyline(points, BORDER, 1.0, true)
	var home := to_screen * _data.home
	for market in _session.data.market_list():
		if _session.economy.is_market_open(market.id):
			_draw_route(home, spot_of(market))
	for market in _session.data.market_list():
		var spot := spot_of(market)
		if market.id == selected:
			draw_circle(spot, MARKER_RADIUS + 5.0, Color.WHITE)
		draw_circle(spot, MARKER_RADIUS + 2.0, BORDER)
		draw_circle(spot, MARKER_RADIUS, _market_color(market))
		_draw_label(spot + Vector2(18, 5), market.display_name)
	_draw_star(home, 12.0)
	_draw_label(home + Vector2(14, 5), "Kayseri")


func _market_color(market: MarketDef) -> Color:
	if _session.economy.is_market_open(market.id):
		return OPEN_COLOR
	return READY_COLOR if _session.facility.stage >= market.unlock_stage else LOCKED_COLOR


func _land_color(country: StringName, home_country: StringName) -> Color:
	if country == home_country:
		return HOME_LAND
	var market_id: Variant = _countries.find_key(country)
	if market_id == null:
		return LAND
	var color := _market_color(_session.data.markets[market_id])
	return LAND.lerp(color, 0.75 if market_id == selected else 0.45)


## Kuzeye doğru kavisli yol.
func _draw_route(from: Vector2, to: Vector2) -> void:
	var middle := (from + to) / 2.0 - Vector2(0.0, from.distance_to(to) * 0.22)
	var points := PackedVector2Array()
	for step in ROUTE_STEPS + 1:
		var t := step / float(ROUTE_STEPS)
		points.append(from.lerp(middle, t).lerp(middle.lerp(to, t), t))
	draw_polyline(points, OPEN_COLOR.lightened(0.25), 3.0, true)


func _draw_label(at: Vector2, text: String) -> void:
	var font := get_theme_default_font()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, 6, BORDER)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, Color.WHITE)


func _draw_star(center: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var angle := -PI / 2.0 + TAU * i / 10.0
		var r := radius if i % 2 == 0 else radius * 0.45
		points.append(center + Vector2(cos(angle), sin(angle)) * r)
	draw_colored_polygon(points, STAR_COLOR)
	points.append(points[0])
	draw_polyline(points, BORDER, 1.5, true)
