class_name IsoDraw
extends RefCounted
## İzometrik şekil ve dokulu zemin çizim yardımcıları.
##
## "base": şeklin zemine değen elmasının merkezi. "half": elmasın yarı genişlik/yüksekliği.

const LEFT_SHADE := 0.2
const RIGHT_SHADE := 0.4
const OUTLINE_SHADE := 0.6
## Bir dokunun kaç hücrede bir tekrarlandığı.
const TILE_CELLS := 4.0


## Hücre alanını (hücre i, [i, i+1)) dokuyla kaplar. Düğümün texture_repeat'i açık olmalı.
static func ground(
	canvas: CanvasItem, grid: IsoGrid, area: Rect2, tile: String, tint := Color.WHITE
) -> void:
	var half := Vector2(grid.tile_size) / 2.0
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for corner: Vector2 in [
		area.position,
		Vector2(area.end.x, area.position.y),
		area.end,
		Vector2(area.position.x, area.end.y)
	]:
		points.append(
			Vector2((corner.x - corner.y) * half.x + half.x, (corner.x + corner.y) * half.y)
		)
		uvs.append(corner / TILE_CELLS)
	canvas.draw_polygon(points, PackedColorArray([tint]), uvs, SpriteBank.tile(tile))


## Zemin üzerinde düz elmas.
static func diamond(canvas: CanvasItem, base: Vector2, half: Vector2, color: Color) -> void:
	canvas.draw_colored_polygon(diamond_points(base, half), color)


static func diamond_points(base: Vector2, half: Vector2) -> PackedVector2Array:
	return PackedVector2Array(
		[
			base + Vector2(0, -half.y),
			base + Vector2(half.x, 0),
			base + Vector2(0, half.y),
			base + Vector2(-half.x, 0),
		]
	)


## Üç görünür yüzlü kutu. Sol yüz biraz, sağ yüz daha çok koyulaştırılır.
static func box(
	canvas: CanvasItem,
	base: Vector2,
	half: Vector2,
	height: float,
	color: Color,
	outline: bool = true
) -> void:
	var lift := Vector2(0, -height)
	var right := base + Vector2(half.x, 0)
	var bottom := base + Vector2(0, half.y)
	var left := base + Vector2(-half.x, 0)
	canvas.draw_colored_polygon(
		PackedVector2Array([left + lift, bottom + lift, bottom, left]), color.darkened(LEFT_SHADE)
	)
	canvas.draw_colored_polygon(
		PackedVector2Array([bottom + lift, right + lift, right, bottom]),
		color.darkened(RIGHT_SHADE)
	)
	var top_face := diamond_points(base + lift, half)
	canvas.draw_colored_polygon(top_face, color)
	if outline:
		top_face.append(top_face[0])
		canvas.draw_polyline(top_face, color.darkened(OUTLINE_SHADE), 1.0)


## Masa: ince tabla ve dört ayak.
static func table(
	canvas: CanvasItem, base: Vector2, half: Vector2, height: float, color: Color
) -> void:
	var leg_half := Vector2(3, 1.5)
	var inset := 0.8
	var leg_color := color.darkened(0.35)
	for corner in [
		Vector2(0, -half.y), Vector2(-half.x, 0), Vector2(half.x, 0), Vector2(0, half.y)
	]:
		box(canvas, base + corner * inset, leg_half, height - 4.0, leg_color, false)
	box(canvas, base + Vector2(0, -(height - 6.0)), half, 6.0, color)


## İzometrik zemine yatırılmış elips (daire) noktaları.
static func ellipse_points(
	center: Vector2, radius: float, segments: int = 20
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in segments:
		var angle := TAU * i / segments
		points.append(center + Vector2(cos(angle) * radius, sin(angle) * radius * 0.5))
	return points


## Dikey düzlemde (izometrik duvar gibi) duran daire: testere bıçağı gibi.
static func upright_circle_points(
	center: Vector2, radius: float, segments: int = 20
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in segments:
		var angle := TAU * i / segments
		points.append(
			(
				center
				+ Vector2(
					cos(angle) * radius * 0.9, sin(angle) * radius + cos(angle) * radius * 0.45
				)
			)
		)
	return points
