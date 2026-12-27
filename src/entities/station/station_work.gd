class_name StationWork
extends RefCounted
## Tezgahta işlenen parçanın çizimi ve çalışanın o andaki hareketi. Parçanın yeri işin gerçek
## ilerlemesinden bulunur. Hesap yapmaz, yalnız görüntüdür.
##
## Ölçüler makinenin 3B modeliyle aynıdır (tools/art/station_models.gd): 1.0 = bir hücre,
## x sağ-aşağı, z sol-aşağı, y yukarı.

## Hücre ölçüsünden ekrana: yatay yarı karo ve yükseklik (30 derecelik kamera).
const HALF_TILE := Vector2(64, 32)
const HEIGHT_SCALE := 78.4
## Kesim gibi işlerde bir parçanın makineden geçiş süresi (1× hızda gerçek saniye, yaklaşık).
const PASS_SECONDS := 7.0
const LOOPING: Array[StringName] = [&"saw", &"sander", &"panel_saw", &"edge_bander"]
## Geçişin bölümleri: parça konur, ilerler, alınır.
const PLACE_END := 0.12
const SLIDE_END := 0.86
const DROP_HEIGHT := 0.1

const ROUGH := Color(0.76, 0.58, 0.37)
const BOARD := Color(0.93, 0.76, 0.52)
const SMOOTH := Color(1.0, 0.87, 0.67)
const BAND := Color(0.42, 0.24, 0.12)
const GROOVE := Color(0.5, 0.33, 0.18)
const CLOTH := Color(0.3, 0.5, 0.64)
const BLADE := Color(0.85, 0.88, 0.91)
const BLADE_MARK := Color(0.5, 0.54, 0.58)
const DUST := Color(0.95, 0.84, 0.62)
const BELT_MARK := Color(0.3, 0.3, 0.32, 0.8)

## Çalışanın hareket döngüsü (saniye) ve bir hareketteki kare sayısı.
const MOTION_SECONDS := 1.3
const FRAMES_PER_ACTION := 8
## Montaj ve döşemede iki hareket arasında geçiş süresi.
const ACTION_SECONDS := 7.0
## Çalışanın makine boyunca durduğu yer (hücre): birinci ve ikinci hareket için.
const STANDS: Dictionary[StringName, Vector2] = {
	&"saw": Vector2(-0.15, -0.15),
	&"sander": Vector2(-0.42, 0.3),
	&"assembly": Vector2(-0.15, -0.15),
	&"paint_booth": Vector2(-0.12, 0.12),
	&"panel_saw": Vector2(-0.2, -0.1),
	&"edge_bander": Vector2(-0.25, 0.3),
	&"upholstery": Vector2(0.1, -0.25),
	&"cnc": Vector2(-0.2, 0.2),
}
const ASSEMBLY_STAGES := 5
const TURN_FRAMES := 12
const TURN_FRAME := Vector2(140, 150)
const TURN_SECONDS := 7.0
const CNC_LINES := 6
const CNC_FIRST_X := 0.14
const CNC_LAST_X := -0.26
## Köprünün ve kafanın modeldeki yeri.
const CNC_HEAD := Vector2(0.07, 0.05)
const CNC_DEPTH := 0.13

var visual: StringName = &""
var busy := false
## Çizilen ilerleme (0–1) ve makinenin çalıştığı süre.
var progress := 0.0
var time := 0.0
var product_id: StringName = &"chair"
var tint_from := ProductShapes.WOOD
var tint_to := ProductShapes.WOOD
var _passes := 1


static func iso(x: float, y: float, z: float) -> Vector2:
	return Vector2((x - z) * HALF_TILE.x, (x + z) * HALF_TILE.y - y * HEIGHT_SCALE)


## Tezgahtaki işi verir. real_seconds: işin 1× hızda yaklaşık süresi.
func set_job(job: ProductionJob, real_seconds: float) -> void:
	busy = job != null
	if job == null:
		return
	product_id = job.product.id
	tint_from = ProductShapes.look_for(job)[1]
	tint_to = ProductShapes.look_after_step(job)[1]
	_passes = maxi(1, roundi(real_seconds / PASS_SECONDS)) if visual in LOOPING else 1


## O anki parçanın makineden geçişi (0: yeni kondu, 1: çıktı).
func phase() -> float:
	return 1.0 if progress >= 1.0 else fmod(progress * _passes, 1.0)


## Çalışanın hareketi: 0 ya da 1 (her makinenin iki hareketi vardır).
func action() -> int:
	match visual:
		&"saw", &"panel_saw":
			return 0 if phase() < PLACE_END or phase() > SLIDE_END else 1
		&"sander", &"edge_bander":
			return 0 if phase() < 0.5 else 1
	return int(time / ACTION_SECONDS) % 2


## Çalışan karesinin sütunu. role: iki kişi çalışırken herkesin sabit hareketi (0 ya da 1);
## tek kişi (-1) iki hareketi sırayla yapar.
func frame(role: int = -1) -> int:
	var motion := action() if role < 0 else role
	return motion * FRAMES_PER_ACTION + int(_motion() * FRAMES_PER_ACTION)


## Çalışanın o harekette makine boyunca durduğu yer (hücre).
func stand_x(role: int = -1) -> float:
	var stand: Vector2 = STANDS.get(visual, Vector2.ZERO)
	return stand.y if (action() if role < 0 else role) == 1 else stand.x


## Arka görselin üstüne, ön katmanın altına.
func draw(canvas: CanvasItem) -> void:
	match visual:
		&"saw":
			_draw_saw(canvas)
		&"sander":
			_draw_sander(canvas)
		&"assembly":
			_draw_assembly(canvas)
		&"paint_booth":
			_draw_paint(canvas)
		&"panel_saw":
			_draw_panel_saw(canvas)
		&"edge_bander":
			_draw_edge_bander(canvas)
		&"upholstery":
			_draw_upholstery(canvas)
		&"cnc":
			_draw_cnc(canvas)


## Çalışırken en üste çizilenler: talaş, boya sisi.
func draw_effects(canvas: CanvasItem) -> void:
	var cutting := phase() > PLACE_END and phase() < SLIDE_END
	match visual:
		&"saw" when cutting:
			_draw_dust(canvas, iso(-0.06, 0.31, 0.05), Vector2(-18, -13))
		&"panel_saw" when cutting:
			_draw_dust(canvas, iso(0.0, 0.31, 0.17), Vector2(-18, -13))
		&"sander":
			_draw_dust(canvas, iso(0.24, 0.28, 0.0), Vector2(12, -9))
		&"cnc":
			var head := _cnc_head()
			_draw_dust(canvas, iso(head.x, 0.26, head.y), Vector2(-9, -9))
		&"paint_booth":
			_draw_spray(canvas)


func _motion() -> float:
	return fmod(time / MOTION_SECONDS, 1.0)


## Parçanın x ekseninde ilerlemesi, konurkenki yüksekliği ve saydamlığı.
func _slide() -> float:
	return clampf((phase() - PLACE_END) / (SLIDE_END - PLACE_END), 0.0, 1.0)


func _drop() -> float:
	return maxf(0.0, 1.0 - phase() / PLACE_END) * DROP_HEIGHT


func _alpha() -> float:
	return minf(clampf(phase() / PLACE_END * 2.0, 0.0, 1.0), (1.0 - phase()) / (1.0 - SLIDE_END))


func _draw_saw(canvas: CanvasItem) -> void:
	if busy:
		var center := lerpf(-0.24, 0.27, _slide())
		_draw_cut_board(canvas, center, 0.36, Vector2(-0.095, 0.25), 0.276, 0.05, -0.085)
	_draw_blade(canvas, Vector3(0, 0.285, 0.05), 0.09)


func _draw_panel_saw(canvas: CanvasItem) -> void:
	if busy:
		var center := lerpf(-0.2, 0.26, _slide())
		_draw_cut_board(canvas, center, 0.44, Vector2(-0.1, 0.3), 0.272, 0.17, -0.025)
	_draw_blade(canvas, Vector3(0.05, 0.28, 0.17), 0.08)


## Levha: bıçağa gelene kadar bütün, bıçaktan sonra ikiye ayrılmış.
func _draw_cut_board(
	canvas: CanvasItem,
	center: float,
	length: float,
	depth: Vector2,
	surface: float,
	blade_z: float,
	cut_x: float
) -> void:
	var y := surface + _drop()
	var color := Color(BOARD, _alpha())
	var start := center - length / 2.0
	var end := center + length / 2.0
	var split := clampf(cut_x, start, end)
	# Tamamen kesilince iki parça birbirinden uzaklaşır.
	var gap := 0.006 + clampf((start - cut_x) / 0.15, 0.0, 1.0) * 0.02
	_slab(canvas, Vector2(start, split), depth, y, color, start)
	_slab(canvas, Vector2(split, end), Vector2(depth.x, blade_z - gap), y, color, start)
	_slab(canvas, Vector2(split, end), Vector2(blade_z + gap, depth.y), y, color, start)


func _draw_sander(canvas: CanvasItem) -> void:
	# Bant döner.
	for i in 7:
		var x := -0.42 + fmod(i * 0.12 + time * 0.05, 0.84)
		canvas.draw_line(iso(x, 0.242, -0.15), iso(x, 0.242, 0.15), BELT_MARK, 1.0)
	if not busy:
		return
	var start := lerpf(-0.42, 0.16, _slide())
	var end := start + 0.26
	var y := 0.241 + _drop()
	var split := clampf(0.0, start, end)
	var depth := Vector2(-0.13, 0.13)
	# Kafanın altından çıkan kısım zımparalanmıştır; geçiş kafanın altında gizlidir.
	_slab(canvas, Vector2(start, split), depth, y, Color(ROUGH, _alpha()), start)
	_slab(canvas, Vector2(split, end), depth, y, Color(SMOOTH, _alpha()), start)


func _draw_edge_bander(canvas: CanvasItem) -> void:
	# Bant makarası döner.
	for i in 3:
		var angle := time * 1.5 + TAU * i / 3.0
		var rim := Vector2(cos(angle), sin(angle)) * 0.1
		canvas.draw_line(
			iso(-0.4 + rim.x * 0.35, 0.354, -0.12 + rim.y * 0.35),
			iso(-0.4 + rim.x, 0.354, -0.12 + rim.y),
			BAND,
			1.2
		)
	if not busy:
		return
	var start := lerpf(-0.45, 0.1, _slide())
	var end := start + 0.34
	var y := 0.268 + _drop()
	_slab(canvas, Vector2(start, end), Vector2(0.05, 0.21), y, Color(BOARD, _alpha()), start)
	var banded := clampf(0.0, start, end)
	if banded < end:
		canvas.draw_colored_polygon(
			PackedVector2Array(
				[
					iso(banded, y, 0.21),
					iso(end, y, 0.21),
					iso(end, y + 0.024, 0.21),
					iso(banded, y + 0.024, 0.21)
				]
			),
			Color(BAND, _alpha())
		)


## Ürün aşağıdan yukarı kurulur: önce ayaklar, sonra gövde. Yandaki parçalar azalır.
func _draw_assembly(canvas: CanvasItem) -> void:
	if not busy:
		return
	var built := progress * ASSEMBLY_STAGES
	if progress < 0.85:
		SpriteBank.draw(canvas, "product_planks", iso(-0.32, 0.29, -0.05), tint_from, 0.8)
	var at := iso(0.02, 0.29, 0.02)
	# Çekiç inerken hafif sarsılır.
	if action() == 0 and _motion() > 0.9:
		at.y += 0.7
	var share := clampf(ceilf(built + 0.01) / ASSEMBLY_STAGES, 0.0, 1.0)
	# Yeni takılan bölüm yavaşça belirir.
	var fresh := clampf(fmod(built, 1.0) * 5.0, 0.0, 1.0)
	var done := maxf(share - 1.0 / ASSEMBLY_STAGES, 0.0)
	var sprite := ProductShapes.sprite_name(product_id)
	SpriteBank.draw_part(canvas, sprite, at, Rect2(0, 1.0 - done, 1, done), tint_to)
	SpriteBank.draw_part(
		canvas, sprite, at, Rect2(0, 1.0 - share, 1, share - done), Color(tint_to, fresh)
	)


## Ürün döner sehpada döner, ham renkten cilalı renge geçer.
func _draw_paint(canvas: CanvasItem) -> void:
	if not busy:
		return
	var turned := fmod(time / TURN_SECONDS, 1.0) * TURN_FRAMES
	var sheet := "turn_" + ProductShapes.sprite_name(product_id).trim_prefix("product_")
	var source := Rect2(Vector2(int(turned) * TURN_FRAME.x, 0), TURN_FRAME)
	var target := Rect2(
		iso(0.05, 0.162, 0.0) + SpriteManifest.OFFSETS[sheet], TURN_FRAME * SpriteBank.PIXEL_SCALE
	)
	canvas.draw_texture_rect_region(
		SpriteBank.texture(sheet), target, source, tint_from.lerp(tint_to, progress)
	)


func _draw_upholstery(canvas: CanvasItem) -> void:
	if not busy:
		return
	# Kumaş soldan sağa kaplanır.
	var sprite := ProductShapes.sprite_name(product_id)
	var at := iso(-0.2, 0.285, 0.0)
	SpriteBank.draw_part(canvas, sprite, at, Rect2(progress, 0, 1.0 - progress, 1), tint_from)
	SpriteBank.draw_part(canvas, sprite, at, Rect2(0, 0, progress, 1), tint_to)
	# Dikiş makinesinin altından geçen kumaş ve inip kalkan iğne.
	var feed := sin(_motion() * TAU) * 0.025 if action() == 0 else 0.0
	var depth := Vector2(0.03 + feed, 0.22 + feed)
	_slab(canvas, Vector2(0.06, 0.26), depth, 0.3, CLOTH, 0.06, 0.006)
	var bob := absf(sin(time * 14.0)) * 0.02 if action() == 0 else 0.02
	canvas.draw_line(iso(0.15, 0.306 + bob, 0.1), iso(0.15, 0.35, 0.1), BLADE_MARK, 1.2)


## Köprü çizgi çizgi ilerler, kafa levhayı oyar.
func _draw_cnc(canvas: CanvasItem) -> void:
	var head := _cnc_head()
	if busy:
		_slab(canvas, Vector2(-0.34, 0.24), Vector2(-0.18, 0.22), 0.232, BOARD, -0.34)
		var line := _cnc_line()
		for i in mini(int(line) + 1, CNC_LINES):
			var x := _cnc_line_x(i)
			var from := -CNC_DEPTH if i % 2 == 0 else CNC_DEPTH
			var to := -from if i < int(line) else head.y - 0.02
			canvas.draw_line(iso(x, 0.257, from + 0.02), iso(x, 0.257, to + 0.02), GROOVE, 3.0)
	var bridge := Vector2(head.x - CNC_HEAD.x, 0.0)
	SpriteBank.draw(
		canvas, "station_cnc_head", iso(bridge.x, 0, head.y - CNC_HEAD.y if busy else 0.0)
	)
	SpriteBank.draw(canvas, "station_cnc_bridge", iso(bridge.x, 0, 0))


func _cnc_line() -> float:
	return minf(progress, 0.9999) * CNC_LINES


func _cnc_line_x(line: int) -> float:
	return lerpf(CNC_FIRST_X, CNC_LAST_X, float(line) / (CNC_LINES - 1))


## Freze kafasının yeri (x, z).
func _cnc_head() -> Vector2:
	if not busy:
		return CNC_HEAD
	var line := int(_cnc_line())
	var share := fmod(_cnc_line(), 1.0)
	var from := -CNC_DEPTH if line % 2 == 0 else CNC_DEPTH
	var z := lerpf(from, -from, clampf(share / 0.85, 0.0, 1.0)) + 0.02
	var next := _cnc_line_x(mini(line + 1, CNC_LINES - 1))
	return Vector2(lerpf(_cnc_line_x(line), next, clampf((share - 0.85) / 0.15, 0.0, 1.0)), z)


## Üç görünür yüzlü ince levha. origin: ahşap damarının başladığı x (parçayla birlikte kayar).
func _slab(
	canvas: CanvasItem,
	along: Vector2,
	depth: Vector2,
	y: float,
	color: Color,
	origin: float,
	thickness := 0.024
) -> void:
	if along.y - along.x < 0.002 or color.a <= 0.01:
		return
	var top := y + thickness
	var front := PackedVector2Array(
		[
			iso(along.x, y, depth.y),
			iso(along.y, y, depth.y),
			iso(along.y, top, depth.y),
			iso(along.x, top, depth.y)
		]
	)
	var side := PackedVector2Array(
		[
			iso(along.y, y, depth.y),
			iso(along.y, y, depth.x),
			iso(along.y, top, depth.x),
			iso(along.y, top, depth.y)
		]
	)
	canvas.draw_colored_polygon(front, color.darkened(0.2))
	canvas.draw_colored_polygon(side, color.darkened(0.42))
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for corner: Vector2 in [
		Vector2(along.x, depth.x),
		Vector2(along.y, depth.x),
		Vector2(along.y, depth.y),
		Vector2(along.x, depth.y)
	]:
		points.append(iso(corner.x, top, corner.y))
		uvs.append(Vector2(corner.x - origin, corner.y - depth.x) * 1.6)
	canvas.draw_polygon(points, PackedColorArray([color]), uvs, SpriteBank.tile("wood"))


## Tablanın üstünde kalan yarım bıçak; dişleri döner.
func _draw_blade(canvas: CanvasItem, center: Vector3, radius: float) -> void:
	var rim := PackedVector2Array()
	for i in 13:
		var angle := PI * i / 12.0
		rim.append(iso(center.x + cos(angle) * radius, center.y + sin(angle) * radius, center.z))
	canvas.draw_colored_polygon(rim, BLADE)
	for i in 8:
		var angle := fmod(time * 9.0 + TAU * i / 8.0, TAU)
		if angle > PI:
			continue
		var tooth := Vector2(cos(angle), sin(angle)) * radius
		canvas.draw_line(
			iso(center.x + tooth.x * 0.45, center.y + tooth.y * 0.45, center.z),
			iso(center.x + tooth.x, center.y + tooth.y, center.z),
			BLADE_MARK,
			1.2
		)


## Bir noktadan sıçrayıp yere düşen talaş.
func _draw_dust(canvas: CanvasItem, from: Vector2, throw: Vector2) -> void:
	for i in 9:
		var life := fmod(time * 1.5 + i * 0.111, 1.0)
		var spread := Vector2(sin(i * 2.4) * 7.0, cos(i * 1.7) * 5.0)
		var at := from + (throw + spread) * life + Vector2(0, 26.0 * life * life)
		canvas.draw_circle(at, 1.5 - life * 0.6, Color(DUST, 0.95 * (1.0 - life)))


## Tabancanın ucu (tools/art/worker_model.gd içindeki boyacı duruşuyla aynı yol).
func _spray_tip() -> Vector2:
	var turn := float(int(_motion() * FRAMES_PER_ACTION)) / FRAMES_PER_ACTION * TAU
	var aim := Vector2(sin(turn) * 0.12, 0.0)
	if action() == 1:
		aim = Vector2(0.0, sin(turn) * 0.1)
	return iso(stand_x() / 1.15 + 0.03 + aim.x, 0.54 + aim.y, 0.24)


func _draw_spray(canvas: CanvasItem) -> void:
	var tip := _spray_tip()
	var target := iso(0.05, 0.36, 0.0)
	var side := (target - tip).orthogonal().normalized() * 11.0
	canvas.draw_colored_polygon(
		PackedVector2Array([tip, target + side, target - side]), Color(tint_to.lightened(0.25), 0.4)
	)
	for i in 12:
		var life := fmod(time * 2.2 + i * 0.083, 1.0)
		var at := tip.lerp(target + side * sin(i * 2.4), life)
		canvas.draw_circle(at, 0.8 + life * 2.6, Color(tint_to.lightened(0.15), 0.7 * (1.0 - life)))
