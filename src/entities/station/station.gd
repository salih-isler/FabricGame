@tool
class_name Station
extends Node2D
## Bir üretim istasyonunun görüntüsü: türüne göre makine görseli, yanında bekleyen ürünler,
## mevcut işin ilerleme çubuğu ve dokununca görünen adı.
## Konumu hücre merkezidir; çizim oradan yukarı doğru yapılır.

const PROGRESS_BAR_SIZE := Vector2(64, 7)
const PROGRESS_BACK_COLOR := Color(0, 0, 0, 0.55)
const PROGRESS_FILL_COLOR := Color(0.35, 0.85, 0.4)
const DUST_COLOR := Color(0.93, 0.82, 0.62, 0.55)
## Üst üste duran tahta demetlerinin yüksekliği.
const PLANK_STACK := 6.5
## Veri dosyasındaki çizim türü → makine görseli.
const SPRITES: Dictionary[StringName, String] = {
	&"saw": "saw",
	&"sander": "sander",
	&"assembly": "assembly",
	&"paint_booth": "paint_booth",
	&"panel_saw": "panel_saw",
	&"edge_bander": "edge_bander",
	&"upholstery": "upholstery",
	&"cnc": "cnc",
}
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
	if highlighted or selected:
		var ring := IsoDraw.diamond_points(Vector2.ZERO, tile_size * 0.5)
		ring.append(ring[0])
		draw_polyline(ring, SELECT_COLOR, 3.0)
	_draw_items(_incoming, input_point() - global_position, false)
	SpriteBank.draw(self, "station_" + String(SPRITES.get(visual, "assembly")), Vector2.ZERO)
	if busy:
		_draw_work_dust()
	_draw_items(_outgoing, output_point() - global_position, true)
	if busy:
		_draw_progress_bar(Vector2(0, -BAR_HEIGHT))
	if broken:
		_draw_broken()
	if blocked:
		_draw_blocked()


## Yanında bekleyen ürünler: tahta demetleri üst üste, biçim almış ürünler yan yana durur.
func _draw_items(jobs: Array[ProductionJob], at: Vector2, finished_step: bool) -> void:
	for i in mini(jobs.size(), MAX_SHOWN_ITEMS):
		var job := jobs[i]
		var look := (
			ProductShapes.look_after_step(job) if finished_step else ProductShapes.look_for(job)
		)
		var planks: bool = look[0] == ProductShapes.Form.PLANKS
		var step := Vector2(0, -PLANK_STACK) if planks else Vector2(10, 5)
		var tint: Color = ProductItem.DEFECT_COLOR if job.is_defective() else look[1]
		ProductShapes.draw(self, at + step * i, job.product.id, look[0], tint)


## Çalışırken uçuşan talaş; boya kabininde boya sisi.
func _draw_work_dust() -> void:
	var paint := visual == &"paint_booth"
	var dust := Color(color.lightened(0.4), 0.3) if paint else DUST_COLOR
	for i in 7:
		var life := fmod(_time * 0.9 + i * 0.143, 1.0)
		var drift := Vector2(sin(i * 2.4) * 22.0 * life, -life * 24.0 - 26.0)
		var radius := 2.0 + life * (5.0 if paint else 2.5)
		draw_circle(drift, radius, Color(dust, dust.a * (1.0 - life)))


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
