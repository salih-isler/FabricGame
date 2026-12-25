class_name WallSegment
extends Node2D
## Binanın ön tarafındaki alçak duvarın bir hücrelik parçası. Atölyenin sıralı (y-sort) nesne
## katmanında durur: konumu duvarın zemindeki orta noktasıdır, böylece duvarın arkasındaki işçi
## duvarın arkasında, önündeki kamyon ya da müşteri önünde çizilir. Ön duvarlar içerisi görünsün
## diye alçaktır (kesit görünümü).

var from := Vector2.ZERO
var to := Vector2.ZERO
var height := 30.0
var color := Color(0.6, 0.6, 0.6)
var cap_color := Color(0.4, 0.4, 0.4)


## Dünya noktaları a ve b arasında parça kurar (düğüm a–b ortasına yerleşir).
static func make(
	a: Vector2, b: Vector2, p_height: float, p_color: Color, p_cap: Color
) -> WallSegment:
	var segment := WallSegment.new()
	segment.position = a.lerp(b, 0.5)
	segment.from = a - segment.position
	segment.to = b - segment.position
	segment.height = p_height
	segment.color = p_color
	segment.cap_color = p_cap
	return segment


func _draw() -> void:
	var up := Vector2(0, -height)
	draw_colored_polygon(PackedVector2Array([from, to, to + up, from + up]), color)
	var cap := Vector2(0, -5)
	draw_colored_polygon(
		PackedVector2Array([from + up, to + up, to + up + cap, from + up + cap]), cap_color
	)
	draw_line(from, to, color.darkened(0.3), 2.0)
