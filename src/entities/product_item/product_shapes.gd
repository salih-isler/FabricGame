class_name ProductShapes
extends RefCounted
## Ürünlerin kodla çizilen küçük izometrik görünümleri (görev 5.2). Montajdan önce ürün bir
## tahta demetidir; montajdan sonra kendi biçimini alır, boyadan sonra cilalı renge döner.

enum Form { PLANKS, SHAPE }

const WOOD := Color(0.87, 0.72, 0.5)
const VARNISH := Color(0.62, 0.38, 0.2)
const FABRIC := Color(0.36, 0.5, 0.62)
const LEG_WIDTH := 2.0
## Bu istasyon türlerinden geçen ürün artık biçimini almıştır.
const ASSEMBLY_TYPES: Array[StringName] = [&"assembly", &"upholstery"]
const PAINT_TYPES: Array[StringName] = [&"painting"]
const UPHOLSTERED: Array[StringName] = [&"sofa", &"armchair"]


## Tezgahtan çıkmış, taşınmayı bekleyen ya da taşınan işin görünümü (son yapılan adım dahil).
static func look_after_step(job: ProductionJob) -> Array:
	return _look(job, job.step_index + 1)


## İşin tamamlanmış adımlarına bakarak biçimi ve rengi seçer.
static func look_for(job: ProductionJob) -> Array:
	return _look(job, job.step_index)


static func _look(job: ProductionJob, done_steps: int) -> Array:
	var assembled := false
	var painted := false
	for index in mini(done_steps, job.product.steps.size()):
		var station := job.product.steps[index].station_id
		assembled = assembled or station in ASSEMBLY_TYPES
		painted = painted or station in PAINT_TYPES
	var color := VARNISH if painted else WOOD
	if assembled and job.product.id in UPHOLSTERED:
		color = FABRIC
	return [Form.SHAPE if assembled else Form.PLANKS, color]


static func draw(
	canvas: CanvasItem, base: Vector2, product_id: StringName, form: Form, color: Color
) -> void:
	if form == Form.PLANKS:
		_planks(canvas, base, color)
		return
	match product_id:
		&"chair":
			_chair(canvas, base, color)
		&"table", &"dining_set":
			_table(canvas, base, color, 14.0, Vector2(30, 15))
		&"coffee_table":
			_table(canvas, base, color, 8.0, Vector2(26, 13))
		&"shelf":
			_cabinet(canvas, base, color, Vector2(20, 8), 30.0, 3, false)
		&"wardrobe", &"bedroom_set":
			_cabinet(canvas, base, color, Vector2(24, 10), 34.0, 0, true)
		&"tv_unit":
			_cabinet(canvas, base, color, Vector2(32, 12), 12.0, 1, true)
		&"sofa":
			_sofa(canvas, base, color, 32.0)
		&"armchair":
			_sofa(canvas, base, color, 20.0)
		_:
			box(canvas, base, Vector2(26, 13), 14.0, color)


## Taban merkezi base olan izometrik kutu; size: (genişlik, derinlik) ekranda.
static func box(
	canvas: CanvasItem, base: Vector2, size: Vector2, height: float, color: Color
) -> void:
	var half := size / 2.0
	var lift := Vector2(0, -height)
	var top := base + Vector2(0, -half.y)
	var right := base + Vector2(half.x, 0)
	var bottom := base + Vector2(0, half.y)
	var left := base + Vector2(-half.x, 0)
	canvas.draw_colored_polygon(
		PackedVector2Array([left + lift, bottom + lift, bottom, left]), color.darkened(0.2)
	)
	canvas.draw_colored_polygon(
		PackedVector2Array([bottom + lift, right + lift, right, bottom]), color.darkened(0.4)
	)
	canvas.draw_colored_polygon(
		PackedVector2Array([top + lift, right + lift, bottom + lift, left + lift]), color
	)


static func _planks(canvas: CanvasItem, base: Vector2, color: Color) -> void:
	for i in 3:
		var offset := Vector2((i - 1) * 3.0, -i * 3.5)
		box(canvas, base + offset, Vector2(30, 7), 3.0, color.lightened(0.05 * i))
	# Bağlama ipi.
	canvas.draw_line(base + Vector2(-4, -12), base + Vector2(-4, 2), Color(0.3, 0.22, 0.14), 1.5)


static func _legs(
	canvas: CanvasItem, base: Vector2, size: Vector2, height: float, color: Color
) -> void:
	var half := size / 2.0 * 0.8
	for corner in [
		Vector2(-half.x, 0), Vector2(half.x, 0), Vector2(0, half.y), Vector2(0, -half.y)
	]:
		var foot: Vector2 = base + corner
		canvas.draw_line(foot, foot + Vector2(0, -height), color.darkened(0.45), LEG_WIDTH)


static func _chair(canvas: CanvasItem, base: Vector2, color: Color) -> void:
	var seat := Vector2(18, 9)
	_legs(canvas, base, seat, 9.0, color)
	box(canvas, base + Vector2(0, -9), seat, 3.0, color)
	# Arkalık: koltuğun arka (sol üst) kenarında ince, yüksek levha.
	box(canvas, base + Vector2(-4, -11), Vector2(10, 3), 14.0, color.darkened(0.05))


static func _table(
	canvas: CanvasItem, base: Vector2, color: Color, height: float, size: Vector2
) -> void:
	_legs(canvas, base, size, height, color)
	box(canvas, base + Vector2(0, -height), size, 3.0, color)


static func _cabinet(
	canvas: CanvasItem,
	base: Vector2,
	color: Color,
	size: Vector2,
	height: float,
	shelves: int,
	doors: bool
) -> void:
	box(canvas, base, size, height, color)
	var half := size / 2.0
	var front_left := base + Vector2(0, half.y)
	var front_right := base + Vector2(half.x, 0)
	var line_color := color.darkened(0.6)
	for i in range(1, shelves + 1):
		var y := Vector2(0, -height * i / float(shelves + 1))
		canvas.draw_line(front_left + y, front_right + y, line_color, 1.0)
	if doors:
		var mid := front_left.lerp(front_right, 0.5)
		canvas.draw_line(mid, mid + Vector2(0, -height), line_color, 1.0)
		for side in [0.4, 0.6]:
			var knob := front_left.lerp(front_right, side) + Vector2(0, -height * 0.5)
			canvas.draw_circle(knob, 1.2, Color(0.85, 0.78, 0.55))


static func _sofa(canvas: CanvasItem, base: Vector2, color: Color, width: float) -> void:
	var depth := 12.0
	box(canvas, base, Vector2(width, depth), 7.0, color.darkened(0.1))
	# Arkalık ve kolçaklar.
	box(canvas, base + Vector2(-3, -4), Vector2(width - 4, 4), 13.0, color)
	box(
		canvas,
		base + Vector2(-width / 2.0 + 4, 2),
		Vector2(5, depth - 2),
		10.0,
		color.lightened(0.05)
	)
	box(
		canvas,
		base + Vector2(width / 2.0 - 4, -2),
		Vector2(5, depth - 2),
		10.0,
		color.lightened(0.05)
	)
