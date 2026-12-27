class_name MenuBackdrop
extends Control
## Açılış menüsünün zemini: dev bir sarı metre, üstünde atölyenin makineleri ve arkada
## ağır ağır dönen testere.

const TEETH := 28
const TURN_SPEED := 0.12
const TAPE_HEIGHT := 92.0
const TICK_GAP := 16.0
## Eşyaların metrenin üst çizgisine binmesi.
const SINK := 3.0
const BLADE := Color("e3b10a")
## [görsel, yatay yer (0–1), büyüklük]
const PROPS := [
	["prop_lumber_rack", 0.52, 1.5],
	["prop_tool_cabinet", 0.965, 1.5],
	["station_paint_booth", 0.86, 1.55],
	["station_saw", 0.66, 1.75],
	["prop_forklift", 0.785, 1.5],
]

var _angle := 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_angle += delta * TURN_SPEED
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiPalette.TAPE)
	_draw_blade(Vector2(size.x * 0.76, size.y * 0.42), size.y * 0.52)
	var ground := size.y - TAPE_HEIGHT
	for prop: Array in PROPS:
		_draw_prop(prop[0], size.x * prop[1], ground + SINK, prop[2])
	_draw_ruler(ground)


## Görselin altı metrenin üstüne oturur.
func _draw_prop(sprite: String, x: float, bottom: float, zoom: float) -> void:
	var height := SpriteBank.texture(sprite).get_height() * SpriteBank.PIXEL_SCALE
	var drop := (SpriteManifest.OFFSETS[sprite].y + height) * zoom
	SpriteBank.draw(self, sprite, Vector2(x, bottom - drop), Color.WHITE, zoom)


func _draw_blade(center: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for index in TEETH:
		var angle := _angle + TAU * index / TEETH
		points.append(center + Vector2.from_angle(angle) * radius * 0.92)
		points.append(center + Vector2.from_angle(angle + 0.05) * radius)
	draw_colored_polygon(points, BLADE)
	draw_circle(center, radius * 0.2, UiPalette.TAPE)
	for index in 5:
		var angle := _angle + TAU * index / 5.0
		draw_circle(
			center + Vector2.from_angle(angle) * radius * 0.62, radius * 0.06, UiPalette.TAPE
		)


func _draw_ruler(top: float) -> void:
	draw_rect(Rect2(0, top, size.x, 4), UiPalette.INK)
	var font := get_theme_font("font", &"HeadLabel")
	for index in int(size.x / TICK_GAP) + 1:
		var x := index * TICK_GAP
		var length := 16.0
		if index % 10 == 0:
			length = 44.0
			var tens := str(index) if index > 0 else ""
			var color := UiPalette.BAD if index % 50 == 0 else UiPalette.INK
			var at := Vector2(x + 8, top + 62)
			draw_string(font, at, tens, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, color)
		elif index % 5 == 0:
			length = 28.0
		draw_line(Vector2(x, top), Vector2(x, top + length), UiPalette.INK, 3.0)
