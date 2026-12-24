class_name OrderDef
extends RefCounted
## Bir sipariş teklifi (data/orders/*.json): kim, hangi üründen kaç tane, birim fiyat,
## hangi gün teklif edilir ve en geç hangi gün teslim edilmelidir.

var id: StringName
var customer: String
var product_id: StringName
var quantity: int
var unit_price: int
var offer_day: int
var due_day: int
var description: String
## Teklifin gelmesi için hikaye koşulları (isteğe bağlı).
var requirements: StoryRequirements


static func from_dict(data: Dictionary, reader: DataReader) -> OrderDef:
	var order := OrderDef.new()
	order.id = StringName(reader.read_string(data, "id"))
	order.customer = reader.read_string(data, "customer")
	order.product_id = StringName(reader.read_string(data, "product"))
	order.quantity = reader.read_int(data, "quantity", 1, 1000)
	order.unit_price = reader.read_int(data, "unit_price", 0, 10000000)
	order.offer_day = reader.read_int(data, "offer_day", 1, 1000)
	order.due_day = reader.read_int(data, "due_day", 1, 1000)
	order.description = reader.read_optional_string(data, "description", "")
	var raw_requirements: Dictionary = (
		data.get("requires", {}) if data.get("requires") is Dictionary else {}
	)
	order.requirements = StoryRequirements.from_dict(raw_requirements, reader)
	if order.due_day < order.offer_day:
		reader.add_error("'due_day' 'offer_day'den önce olamaz")
	return order


func total_price() -> int:
	return quantity * unit_price
