class_name CustomerDef
extends RefCounted
## Bir müşteri tipi (data/customers/*.json): sipariş üretici bunlardan teklif üretir.
## market boşsa yurt içi (₺), doluysa o pazarın parasıyla ihracat siparişidir.

var id: StringName
var display_name: String
var market_id: StringName = &""
var stage_min: int
var products: Array[StringName] = []
var quantity: Vector2i
var due_days: Vector2i
## Ürünün liste fiyatına uygulanan çarpan aralığı.
var price_factor: Vector2
var descriptions: Array[String] = []


static func from_dict(data: Dictionary, reader: DataReader) -> CustomerDef:
	var customer := CustomerDef.new()
	customer.id = StringName(reader.read_string(data, "id"))
	customer.display_name = reader.read_string(data, "name")
	customer.market_id = StringName(reader.read_optional_string(data, "market", ""))
	customer.stage_min = reader.read_int(data, "stage_min", 1, 10)
	for product in reader.read_string_array(data, "products", false):
		customer.products.append(StringName(product))
	customer.quantity = reader.read_vector2i(data, "quantity", 1, 1000)
	customer.due_days = reader.read_vector2i(data, "due_days", 1, 60)
	var factor := reader.read_array(data, "price_factor")
	if factor.size() == 2:
		customer.price_factor = Vector2(float(factor[0]), float(factor[1]))
	else:
		reader.add_error("'price_factor' iki sayılık liste olmalı")
		customer.price_factor = Vector2.ONE
	customer.descriptions = reader.read_string_array(data, "descriptions", false)
	return customer


func is_export() -> bool:
	return market_id != &""
