class_name ProductDef
extends RefCounted
## Bir ürünün tanımı (data/products/*.json): satış fiyatı, malzeme maliyeti ve
## sırayla geçeceği istasyonlar.

var id: StringName
var display_name: String
var sale_price: int
var material_cost: int
var steps: Array[ProductStep] = []


static func from_dict(data: Dictionary, reader: DataReader) -> ProductDef:
	var product := ProductDef.new()
	product.id = StringName(reader.read_string(data, "id"))
	product.display_name = reader.read_string(data, "name")
	product.sale_price = reader.read_int(data, "sale_price", 0, 10000000)
	product.material_cost = reader.read_int(data, "material_cost", 0, 10000000)
	for raw_step in reader.read_array(data, "steps"):
		if raw_step is Dictionary:
			product.steps.append(ProductStep.from_dict(raw_step, reader))
		else:
			reader.add_error("'steps' içindeki her öğe nesne olmalı")
	return product


func total_minutes() -> int:
	var total := 0
	for step in steps:
		total += step.minutes
	return total
