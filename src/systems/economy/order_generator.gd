class_name OrderGenerator
extends RefCounted
## İlk haftanın elle yazılmış siparişlerinden sonra her sabah müşteri tiplerinden teklif üretir.
## Teklif sayısı = temel + aşama başına ek + itibar etkisi + satış müdürleri. Yalnız bu aşamada
## makinesi alınabilen ürünler istenir; açık ihracat pazarlarının müşterileri de teklif verir.
## Bütün rastgelelik oturumun tohumlu üretecinden gelir.

const MIN_OFFERS := 1
## Satış müdürü fazla söz veriyorsa ek tekliflerin teslim süresi bu kadar kısalır.
const OVERPROMISE_DAYS := 2


## Bu aşamada istenebilecek ürün: bütün istasyon türleri bu aşamaya kadar açılmış.
static func product_available(data: GameData, product_id: StringName, stage: int) -> bool:
	for step in data.products[product_id].steps:
		if not data.stations.has(step.station_id) or data.stations[step.station_id].stage > stage:
			return false
	return true


static func offer_count(data: GameData, stage: int, reputation: int, extra: int) -> int:
	var config := data.config
	var count := config.orders_base + config.orders_per_stage * (stage - 1)
	count += floori((reputation - 50) / float(config.orders_reputation_step))
	return maxi(MIN_OFFERS, count + extra)


static func generate(
	data: GameData,
	day: int,
	stage: int,
	reputation: int,
	extra_offers: int,
	overpromise: bool,
	open_markets: Array[StringName],
	rates: Dictionary,
	rng: RandomNumberGenerator
) -> Array[OrderDef]:
	var customers: Array[CustomerDef] = []
	for customer in data.customer_list():
		if customer.stage_min > stage:
			continue
		if customer.is_export() and customer.market_id not in open_markets:
			continue
		if _products_for(data, customer, stage).is_empty():
			continue
		customers.append(customer)
	var result: Array[OrderDef] = []
	if customers.is_empty():
		return result
	var count := offer_count(data, stage, reputation, extra_offers)
	for index in count:
		var customer := customers[rng.randi() % customers.size()]
		var order := _make_order(data, customer, day, stage, index, rates, rng)
		if overpromise and index >= count - extra_offers:
			order.due_day = maxi(day, order.due_day - OVERPROMISE_DAYS)
		result.append(order)
	return result


static func _products_for(data: GameData, customer: CustomerDef, stage: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for product_id in customer.products:
		if data.products.has(product_id) and product_available(data, product_id, stage):
			result.append(product_id)
	return result


static func _make_order(
	data: GameData,
	customer: CustomerDef,
	day: int,
	stage: int,
	index: int,
	rates: Dictionary,
	rng: RandomNumberGenerator
) -> OrderDef:
	var products := _products_for(data, customer, stage)
	var product := data.products[products[rng.randi() % products.size()]]
	var order := OrderDef.new()
	order.id = StringName("gen_%d_%d" % [day, index])
	order.customer = customer.display_name
	order.product_id = product.id
	# Büyük aşamalarda adetler biraz artar.
	var scale := 1.0 + 0.15 * (stage - 1)
	order.quantity = maxi(
		1, roundi(rng.randi_range(customer.quantity.x, customer.quantity.y) * scale)
	)
	order.offer_day = day
	order.due_day = day + rng.randi_range(customer.due_days.x, customer.due_days.y)
	order.description = customer.descriptions[rng.randi() % customer.descriptions.size()]
	order.requirements = StoryRequirements.new()
	order.generated = true
	var factor := rng.randf_range(customer.price_factor.x, customer.price_factor.y)
	order.unit_price = roundi(product.sale_price * factor / 50.0) * 50
	if customer.is_export():
		order.market_id = customer.market_id
		var rate: float = rates.get(customer.market_id, data.markets[customer.market_id].start_rate)
		order.foreign_unit_price = snappedf(product.sale_price * factor / rate, 0.01)
	return order
