class_name ProductShapes
extends RefCounted
## Ürünlerin küçük izometrik görünümleri (görev 5.2). Montajdan önce ürün bir
## tahta demetidir; montajdan sonra kendi biçimini alır, boyadan sonra cilalı renge döner.

enum Form { PLANKS, SHAPE }

const WOOD := Color(0.87, 0.72, 0.5)
const VARNISH := Color(0.62, 0.38, 0.2)
const FABRIC := Color(0.36, 0.5, 0.62)
## Ürün → görsel; takımlar ana parçalarıyla gösterilir.
const SPRITES: Dictionary[StringName, String] = {
	&"chair": "chair",
	&"table": "table",
	&"dining_set": "table",
	&"coffee_table": "coffee_table",
	&"shelf": "shelf",
	&"wardrobe": "wardrobe",
	&"bedroom_set": "wardrobe",
	&"tv_unit": "tv_unit",
	&"sofa": "sofa",
	&"armchair": "armchair",
}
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


static func sprite_name(product_id: StringName) -> String:
	return "product_" + String(SPRITES.get(product_id, "table"))


static func draw(
	canvas: CanvasItem, base: Vector2, product_id: StringName, form: Form, color: Color
) -> void:
	var sprite := "product_planks" if form == Form.PLANKS else sprite_name(product_id)
	SpriteBank.draw(canvas, sprite, base, color)
