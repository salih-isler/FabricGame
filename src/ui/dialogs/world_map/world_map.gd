class_name WorldMapView
extends Control
## Geçici, kodla çizilen stilize dünya haritası: kara parçaları, Kayseri yıldızı, pazarlar ve
## açık pazarlara giden yollar. Konumlar 0–1 aralığındadır (MarketDef.map_position).

const OCEAN := Color(0.16, 0.27, 0.36)
const LAND := Color(0.55, 0.5, 0.38)
const LAND_EDGE := Color(0.4, 0.36, 0.27)
const HOME := Vector2(0.56, 0.47)
const OPEN_COLOR := Color(0.4, 0.95, 0.5)
const LOCKED_COLOR := Color(0.75, 0.72, 0.66)
## Kaba kıta çizgileri (0–1 aralığında).
const LANDS := [
	# Avrupa
	[
		Vector2(0.36, 0.2),
		Vector2(0.5, 0.14),
		Vector2(0.58, 0.2),
		Vector2(0.54, 0.36),
		Vector2(0.46, 0.44),
		Vector2(0.38, 0.4),
		Vector2(0.34, 0.3)
	],
	# Asya ve Orta Doğu
	[
		Vector2(0.54, 0.14),
		Vector2(0.9, 0.12),
		Vector2(0.95, 0.34),
		Vector2(0.8, 0.5),
		Vector2(0.68, 0.66),
		Vector2(0.6, 0.6),
		Vector2(0.52, 0.44),
		Vector2(0.58, 0.28)
	],
	# Afrika
	[
		Vector2(0.38, 0.5),
		Vector2(0.56, 0.52),
		Vector2(0.6, 0.66),
		Vector2(0.52, 0.92),
		Vector2(0.44, 0.9),
		Vector2(0.36, 0.64)
	],
	# Kuzey Amerika
	[
		Vector2(0.04, 0.16),
		Vector2(0.28, 0.12),
		Vector2(0.27, 0.32),
		Vector2(0.18, 0.5),
		Vector2(0.1, 0.46),
		Vector2(0.04, 0.3)
	],
	# Güney Amerika
	[
		Vector2(0.18, 0.56),
		Vector2(0.28, 0.6),
		Vector2(0.24, 0.9),
		Vector2(0.19, 0.88),
		Vector2(0.16, 0.68)
	],
]

var _session: GameSession


func bind(session: GameSession) -> void:
	_session = session
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, OCEAN)
	for land: Array in LANDS:
		var points := PackedVector2Array()
		for point in land:
			points.append(point * size)
		draw_colored_polygon(points, LAND)
		points.append(points[0])
		draw_polyline(points, LAND_EDGE, 2.0)
	if _session == null:
		return
	var home := HOME * size
	var font := get_theme_default_font()
	for market in _session.data.market_list():
		var spot := market.map_position * size
		var is_open := _session.economy.is_market_open(market.id)
		if is_open:
			draw_line(home, spot, Color(OPEN_COLOR, 0.7), 2.0)
		draw_circle(spot, 8.0, OPEN_COLOR if is_open else LOCKED_COLOR)
		draw_string(
			font,
			spot + Vector2(10, 5),
			market.display_name,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			14,
			Color.WHITE
		)
	_draw_star(home, 10.0, Color(1.0, 0.82, 0.3))
	draw_string(
		font, home + Vector2(12, 18), "Kayseri", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE
	)


func _draw_star(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var angle := -PI / 2.0 + TAU * i / 10.0
		var r := radius if i % 2 == 0 else radius * 0.45
		points.append(center + Vector2(cos(angle), sin(angle)) * r)
	draw_colored_polygon(points, color)
