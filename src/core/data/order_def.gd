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
## İhracat siparişiyse pazar kimliği; yurt içiyse boş.
var market_id: StringName = &""
## İhracatta birim fiyat pazarın parasıyla (₺ karşılığı tahsilat günü kurla bulunur).
var foreign_unit_price: float = 0.0
## Sipariş üreticinin oluşturduğu sipariş mi (kayda tam olarak yazılır).
var generated := false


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


func is_export() -> bool:
	return market_id != &""


func total_price() -> int:
	return quantity * unit_price


## Kayıt için (üretilen siparişler veri dosyasında yoktur).
func to_dict() -> Dictionary:
	return {
		"id": String(id),
		"customer": customer,
		"product": String(product_id),
		"quantity": quantity,
		"unit_price": unit_price,
		"offer_day": offer_day,
		"due_day": due_day,
		"description": description,
		"market": String(market_id),
		"foreign_unit_price": foreign_unit_price,
	}


static func from_saved(data: Dictionary) -> OrderDef:
	var reader := DataReader.new("kayıt")
	var order := from_dict(data, reader)
	order.market_id = StringName(data.get("market", ""))
	order.foreign_unit_price = float(data.get("foreign_unit_price", 0.0))
	order.generated = true
	return order
