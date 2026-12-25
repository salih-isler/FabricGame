@tool
class_name Station
extends Node2D
## Bir üretim istasyonunun görüntüsü: türüne göre kodla çizilen tezgah ya da kabin, adı,
## mevcut işin ilerleme çubuğu ve kuyrukta bekleyen iş sayısı.
## Konumu hücre merkezidir; çizim oradan yukarı doğru yapılır.

const PROGRESS_BAR_SIZE := Vector2(64, 7)
const PROGRESS_BACK_COLOR := Color(0, 0, 0, 0.55)
const PROGRESS_FILL_COLOR := Color(0.35, 0.85, 0.4)
const WOOD_COLOR := Color(0.6, 0.43, 0.26)
const METAL_COLOR := Color(0.62, 0.65, 0.68)
const BENCH_HEIGHT := 30.0
## İlerleme çubuğunun tabana göre yüksekliği.
const BAR_HEIGHT := 78.0
## Ürünün tezgaha konduğu yükseklik.
const WORK_HEIGHT := 34.0
## Yanında gösterilen en fazla bekleyen ürün; fazlası sayıyla yazılır.
const MAX_SHOWN_ITEMS := 3
const SELECT_COLOR := Color(1.0, 0.85, 0.3, 0.9)

@export var visual: StringName = &"bench":
	set(value):
		visual = value
		queue_redraw()
@export var color: Color = Color.GRAY:
	set(value):
		color = value
		queue_redraw()
@export var tile_size: Vector2 = Vector2(128, 64):
	set(value):
		tile_size = value
		queue_redraw()

var station_id: StringName
var cell: Vector2i
var progress: float = 0.0
var busy := false
var queue_count := 0
## Arızalıysa duman ve kırmızı uyarı çizilir.
var broken := false:
	set(value):
		broken = value
		queue_redraw()
## Depo dolu: son adımı biten ürün makinede bekliyor.
var blocked := false:
	set(value):
		blocked = value
		queue_redraw()
var highlighted := false:
	set(value):
		highlighted = value
		queue_redraw()
## Oyuncu dokundu: adı ve çevre çizgisi yalnız bu sırada görünür.
var selected := false:
	set(value):
		selected = value
		_name_label.visible = value
		queue_redraw()
var _incoming: Array[ProductionJob] = []
var _outgoing: Array[ProductionJob] = []
var _time := 0.0
## Çizilen ilerleme; gerçek değere yumuşakça yetişir (dakika sıçramaları görünmez).
var _shown_progress := 0.0

@onready var _name_label: Label = $NameLabel
@onready var _queue_label: Label = $QueueLabel


func setup(
	definition: StationDef, p_cell: Vector2i, world_position: Vector2, instance_id: StringName = &""
) -> void:
	station_id = instance_id if instance_id != &"" else definition.id
	cell = p_cell
	position = world_position
	color = definition.color
	visual = definition.visual
	name = String(station_id).to_pascal_case()
	_name_label.text = definition.display_name
	set_queue_count(0)


func set_progress(ratio: float, is_busy: bool) -> void:
	progress = clampf(ratio, 0.0, 1.0)
	busy = is_busy
	queue_redraw()


func set_queue_count(count: int) -> void:
	queue_count = count
	_queue_label.text = "+%d" % count
	_queue_label.visible = count > 0


## Tezgahın solunda sırasını bekleyen, sağında taşınmayı bekleyen ürünler.
func set_items(incoming: Array[ProductionJob], outgoing: Array[ProductionJob]) -> void:
	_incoming = incoming.duplicate()
	_outgoing = outgoing.duplicate()
	_queue_label.visible = queue_count > MAX_SHOWN_ITEMS
	queue_redraw()


## Taşıyıcının ürün bıraktığı yer (tezgahın sol arkası) ve aldığı yer (sağ önü).
func input_point() -> Vector2:
	return global_position + Vector2(-tile_size.x * 0.42, -tile_size.y * 0.1)


func output_point() -> Vector2:
	return global_position + Vector2(tile_size.x * 0.36, tile_size.y * 0.3)


## Ürün görsellerinin gelip gittiği nokta (tezgahın üstü).
func top_point() -> Vector2:
	return global_position + Vector2(0, -WORK_HEIGHT) * global_scale.y


## İşçinin çalışırken durduğu nokta: tezgahın sol önü.
func worker_point() -> Vector2:
	return global_position + Vector2(-tile_size.x * 0.3, tile_size.y * 0.32)


func _process(delta: float) -> void:
	# Çalışan makinelerin hareketli parçaları için.
	if (busy or broken) and not Engine.is_editor_hint():
		_time += delta
		if progress < _shown_progress:
			_shown_progress = progress
		else:
			_shown_progress = lerpf(_shown_progress, progress, 1.0 - exp(-8.0 * delta))
		queue_redraw()


func _draw() -> void:
	var half := tile_size * 0.38
	if highlighted or selected:
		var ring := IsoDraw.diamond_points(Vector2.ZERO, tile_size * 0.5)
		ring.append(ring[0])
		draw_polyline(ring, SELECT_COLOR, 3.0)
	IsoDraw.diamond(self, Vector2(0, 2), half * 1.05, Color(0, 0, 0, 0.18))
	match visual:
		&"saw":
			_draw_saw(half)
		&"sander":
			_draw_sander(half)
		&"assembly":
			_draw_assembly(half)
		&"paint_booth":
			_draw_paint_booth(half)
		&"panel_saw":
			_draw_panel_saw(half)
		&"edge_bander":
			_draw_edge_bander(half)
		&"upholstery":
			_draw_upholstery(half)
		&"cnc":
			_draw_cnc(half)
		_:
			IsoDraw.table(self, Vector2.ZERO, half, BENCH_HEIGHT, WOOD_COLOR)
	if busy:
		_draw_progress_bar(Vector2(0, -BAR_HEIGHT))
	if broken:
		_draw_broken()
	if blocked:
		_draw_blocked()


func _draw_saw(half: Vector2) -> void:
	IsoDraw.box(self, Vector2.ZERO, half, BENCH_HEIGHT, color.darkened(0.1))
	var top := Vector2(0, -BENCH_HEIGHT)
	IsoDraw.diamond(self, top, half * 0.92, METAL_COLOR)
	# Bıçak: döndükçe dişleri kayar.
	var blade_center := top + Vector2(0, -10)
	var blade := IsoDraw.upright_circle_points(blade_center, 13.0)
	draw_colored_polygon(blade, METAL_COLOR.lightened(0.25))
	for i in 6:
		var angle := _time * 12.0 + TAU * i / 6.0
		var tooth := blade_center + Vector2(cos(angle) * 11.0, sin(angle) * 11.0 + cos(angle) * 5.0)
		draw_circle(tooth, 1.6, METAL_COLOR.darkened(0.4))
	draw_colored_polygon(
		PackedVector2Array(
			[
				blade_center + Vector2(-14, -10),
				blade_center + Vector2(10, -16),
				blade_center + Vector2(12, -10),
				blade_center + Vector2(-12, -4),
			]
		),
		color
	)
	if busy:
		for i in 3:
			var dust := top + Vector2(14 + i * 5, -4 - fmod(_time * 30.0 + i * 7.0, 18.0))
			draw_circle(dust, 1.5, Color(0.9, 0.8, 0.6, 0.8))


func _draw_sander(half: Vector2) -> void:
	IsoDraw.table(self, Vector2.ZERO, half, BENCH_HEIGHT, WOOD_COLOR)
	var top := Vector2(0, -BENCH_HEIGHT)
	IsoDraw.box(self, top + Vector2(-8, -2), Vector2(18, 9), 14.0, color)
	var drum_center := top + Vector2(10, -10)
	draw_colored_polygon(IsoDraw.ellipse_points(drum_center, 9.0), METAL_COLOR.darkened(0.2))
	var spin := sin(_time * 25.0) * 3.0
	draw_line(
		drum_center + Vector2(-6 + spin, 0), drum_center + Vector2(6 + spin, 0), METAL_COLOR, 2.0
	)
	if busy:
		for i in 4:
			var dust := drum_center + Vector2(-10 + i * 6, -fmod(_time * 20.0 + i * 5.0, 16.0))
			draw_circle(dust, 2.0, Color(0.95, 0.88, 0.7, 0.6))


func _draw_assembly(half: Vector2) -> void:
	var wide := Vector2(half.x * 1.15, half.y * 1.15)
	IsoDraw.table(self, Vector2.ZERO, wide, BENCH_HEIGHT, WOOD_COLOR.lightened(0.08))
	var top := Vector2(0, -BENCH_HEIGHT)
	# Yarım kalmış sandalye iskeleti.
	var frame_color := Color(0.85, 0.68, 0.45)
	var seat := top + Vector2(-6, -12)
	draw_colored_polygon(IsoDraw.diamond_points(seat, Vector2(11, 5.5)), frame_color)
	for leg in [Vector2(-11, 0), Vector2(11, 0), Vector2(0, 5.5)]:
		draw_line(seat + leg, seat + leg + Vector2(0, 11), frame_color.darkened(0.3), 2.0)
	draw_line(seat + Vector2(-11, 0), seat + Vector2(-11, -16), frame_color.darkened(0.2), 2.0)
	draw_line(seat + Vector2(0, -5.5), seat + Vector2(0, -21), frame_color.darkened(0.2), 2.0)
	# Çekiç.
	var hammer := top + Vector2(16, -3)
	var swing := sin(_time * 10.0) * 4.0 if busy else 0.0
	draw_line(hammer, hammer + Vector2(8, -6 + swing), WOOD_COLOR.darkened(0.3), 2.5)
	draw_rect(Rect2(hammer + Vector2(6, -10 + swing), Vector2(7, 4)), METAL_COLOR.darkened(0.3))
	IsoDraw.box(self, top + Vector2(12, 6), Vector2(6, 3), 5.0, color)


func _draw_paint_booth(half: Vector2) -> void:
	var booth := half * 1.1
	var wall_height := 62.0
	var back_top := Vector2(0, -booth.y)
	var left := Vector2(-booth.x, 0)
	var right := Vector2(booth.x, 0)
	var up := Vector2(0, -wall_height)
	draw_colored_polygon(
		PackedVector2Array([left, back_top, back_top + up, left + up]), color.darkened(0.15)
	)
	draw_colored_polygon(
		PackedVector2Array([back_top, right, right + up, back_top + up]), color.darkened(0.35)
	)
	IsoDraw.diamond(self, Vector2.ZERO, booth * 0.95, Color(0.3, 0.3, 0.32))
	for i in range(-2, 3):
		var a := Vector2(i * booth.x * 0.3, -booth.y * 0.6)
		draw_line(a, a + Vector2(booth.x * 0.3, booth.y * 0.6), Color(0.2, 0.2, 0.22), 1.0)
	# Boya kovası ve askıdaki ürün.
	IsoDraw.box(self, Vector2(-14, 6), Vector2(6, 3), 10.0, color.lightened(0.3))
	draw_line(Vector2(6, -wall_height + 8), Vector2(6, -24), METAL_COLOR, 1.5)
	IsoDraw.box(self, Vector2(6, -14), Vector2(9, 4.5), 10.0, Color(0.87, 0.72, 0.5))
	if busy:
		for i in 5:
			var mist := Vector2(-4 + i * 3, -30 + sin(_time * 8.0 + i) * 4.0)
			draw_circle(mist, 3.0, Color(color.r, color.g, color.b, 0.35))


func _draw_progress_bar(anchor: Vector2) -> void:
	var origin := anchor + Vector2(-PROGRESS_BAR_SIZE.x / 2.0, 0)
	draw_rect(Rect2(origin, PROGRESS_BAR_SIZE), PROGRESS_BACK_COLOR)
	var fill := Vector2(PROGRESS_BAR_SIZE.x * _shown_progress, PROGRESS_BAR_SIZE.y)
	draw_rect(Rect2(origin, fill), PROGRESS_FILL_COLOR)


## Yeni kurulan makine yaylanarak belirir.
func appear() -> void:
	var base_scale := scale
	scale = base_scale * 0.2
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", base_scale, 0.45).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	tween.tween_property(self, "modulate:a", 1.0, 0.25)


func _draw_blocked() -> void:
	var mark := Vector2(26, -BAR_HEIGHT + 2)
	draw_rect(Rect2(mark - Vector2(10, 10), Vector2(20, 20)), Color(0.95, 0.6, 0.1))
	draw_line(mark + Vector2(0, -6), mark + Vector2(0, 2), Color.WHITE, 2.5)
	draw_circle(mark + Vector2(0, 6), 1.5, Color.WHITE)


func _draw_broken() -> void:
	for i in 4:
		var rise := fmod(_time * 18.0 + i * 9.0, 36.0)
		var puff := Vector2(-6 + i * 4, -BENCH_HEIGHT - 10 - rise)
		draw_circle(puff, 5.0 + rise * 0.12, Color(0.25, 0.25, 0.25, 0.55 - rise / 80.0))
	var mark := Vector2(0, -BAR_HEIGHT + 4)
	draw_circle(mark, 11.0, Color(0.75, 0.15, 0.12))
	draw_line(mark + Vector2(-5, -5), mark + Vector2(5, 5), Color.WHITE, 2.5)
	draw_line(mark + Vector2(5, -5), mark + Vector2(-5, 5), Color.WHITE, 2.5)


func _draw_panel_saw(half: Vector2) -> void:
	# Geniş masalı daire testere: uzun tabla, ortada bıçak, kenarda paralel cetvel.
	var wide := Vector2(half.x * 1.2, half.y * 1.2)
	IsoDraw.box(self, Vector2.ZERO, wide * 0.7, BENCH_HEIGHT - 6.0, color.darkened(0.2))
	var top := Vector2(0, -BENCH_HEIGHT)
	IsoDraw.diamond(self, top, wide, METAL_COLOR.lightened(0.1))
	var blade_center := top + Vector2(0, -8)
	draw_colored_polygon(
		IsoDraw.upright_circle_points(blade_center, 10.0), METAL_COLOR.lightened(0.3)
	)
	for i in 5:
		var angle := _time * 14.0 + TAU * i / 5.0
		var tooth := blade_center + Vector2(cos(angle) * 9.0, sin(angle) * 9.0 + cos(angle) * 4.0)
		draw_circle(tooth, 1.4, METAL_COLOR.darkened(0.4))
	draw_line(top + Vector2(-wide.x * 0.6, -2), top + Vector2(0, -wide.y * 0.9), color, 3.0)


func _draw_edge_bander(half: Vector2) -> void:
	# Kenar bantlama: uzun gövde, üstte bant makarası, yandan geçen levha.
	IsoDraw.box(
		self, Vector2.ZERO, Vector2(half.x * 1.15, half.y * 0.75), BENCH_HEIGHT + 6.0, color
	)
	var top := Vector2(0, -BENCH_HEIGHT - 6.0)
	var reel := top + Vector2(-10, -10)
	draw_circle(reel, 9.0, Color(0.25, 0.25, 0.28))
	draw_circle(reel, 4.0, Color(0.85, 0.75, 0.45))
	var spin := _time * 6.0
	draw_line(reel, reel + Vector2(cos(spin), sin(spin)) * 8.0, Color(0.6, 0.6, 0.6), 1.5)
	IsoDraw.box(self, top + Vector2(12, 4), Vector2(14, 7), 4.0, Color(0.87, 0.72, 0.5))


func _draw_upholstery(half: Vector2) -> void:
	# Döşeme tezgahı: masa üstünde kumaş topu ve yarım kanepe minderi, yanda dikiş makinesi.
	IsoDraw.table(self, Vector2.ZERO, half * 1.1, BENCH_HEIGHT, WOOD_COLOR.lightened(0.05))
	var top := Vector2(0, -BENCH_HEIGHT)
	IsoDraw.box(self, top + Vector2(-8, 0), Vector2(16, 8), 8.0, color.lightened(0.1))
	draw_circle(top + Vector2(14, -6), 6.0, color.darkened(0.2))
	var machine := top + Vector2(10, 6)
	IsoDraw.box(self, machine, Vector2(6, 3), 10.0, Color(0.9, 0.9, 0.88))
	var needle := sin(_time * 30.0) * 2.0 if busy else 0.0
	draw_line(machine + Vector2(-4, -10), machine + Vector2(-4, -6 + needle), METAL_COLOR, 1.5)


func _draw_cnc(half: Vector2) -> void:
	# CNC: kapalı kabin, cam kapak, üstte gezen kafa ve yanıp sönen ışık.
	var cabin := half * 1.1
	IsoDraw.box(self, Vector2.ZERO, cabin, 48.0, Color(0.85, 0.87, 0.9))
	var top := Vector2(0, -48.0)
	IsoDraw.diamond(self, top, cabin * 0.8, color)
	var travel := sin(_time * 2.5) * cabin.x * 0.4 if busy else 0.0
	IsoDraw.box(self, top + Vector2(travel, 0), Vector2(6, 3), 8.0, METAL_COLOR.darkened(0.2))
	var lamp_on := busy and fmod(_time, 1.0) < 0.5
	draw_circle(
		top + Vector2(cabin.x * 0.7, -6),
		3.0,
		Color(0.3, 1.0, 0.4) if lamp_on else Color(0.2, 0.35, 0.2)
	)
