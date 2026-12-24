class_name EconomySystem
extends RefCounted
## Para, sipariş teklifleri ve kabul edilen siparişler. Gün sonunda biten ürünleri
## siparişlere teslim eder, maaşları öder, borç taksitini keser ve rapor üretir.

signal money_changed(money: int)
signal offers_changed
signal orders_changed
## Borç taksiti ödenemedi; oyun biter.
signal bankrupt(report: DayReport)

var money: int
## Bugün kabul edilebilecek teklifler.
var offers: Array[OrderDef] = []
## Kabul edilmiş, henüz tamamlanmamış siparişler (teslim gününe göre sıralı).
var accepted: Array[OrderState] = []
var completed: Array[OrderState] = []
var failed: Array[OrderState] = []
var _data: GameData
var _materials_today := 0
var _investments_today := 0
var _other_today := 0
var _rejected_seen := 0


func _init(data: GameData) -> void:
	_data = data
	money = data.config.starting_money


## Sabah: o günün tekliflerini açar (koşulu tutanlar). Dünden kalan teklifler düşer.
func open_day(day: int, flags: Array[StringName] = [], rejected: int = 0) -> void:
	offers.clear()
	for order in _data.orders_offered_on(day):
		if order.requirements.is_met(flags, rejected, money):
			offers.append(order)
	offers_changed.emit()


func accept(order_id: StringName) -> bool:
	for offer in offers:
		if offer.id == order_id:
			offers.erase(offer)
			accepted.append(OrderState.new(offer))
			accepted.sort_custom(_by_due_day)
			offers_changed.emit()
			orders_changed.emit()
			return true
	return false


## Malzemesi alınabilir mi (kasa kredi sınırının altına inmeden)?
func can_afford(cost: int) -> bool:
	return money - cost >= -_data.config.credit_limit


## Üretime alınan ürünün malzemesini öder. Para yetmezse false.
func pay_materials(product: ProductDef) -> bool:
	if not can_afford(product.material_cost):
		return false
	_change_money(-product.material_cost)
	_materials_today += product.material_cost
	return true


## Hikaye sonuçlarından gelen para değişimi (indirim, tamir, yemek...). Gün sonu raporunda
## "Diğer" olarak görünür.
func adjust_money(amount: int) -> void:
	_change_money(amount)
	_other_today += amount


## Eklenti gibi yatırımlar: kredi kullanılmaz, kasada para olmalı.
func spend_investment(amount: int) -> bool:
	if money < amount:
		return false
	_change_money(-amount)
	_investments_today += amount
	return true


## Bir ürün için bekleyen sipariş adedi (kabul edilmiş siparişlerde kalan).
func demand_for(product_id: StringName) -> int:
	var total := 0
	for order in accepted:
		if order.definition.product_id == product_id:
			total += order.remaining()
	return total


func daily_wages(workers: WorkerSystem) -> int:
	var total := 0
	for worker in workers.worker_list():
		total += worker.definition.daily_wage
	return total


## Gün sonu: teslimat, maaş, taksit, süresi geçen siparişler ve rapor.
## delivery_capacity: o gün en fazla kaç ürün teslim edilebilir (negatifse sınırsız).
func close_day(
	day: int, production: ProductionSystem, workers: WorkerSystem, delivery_capacity: int = -1
) -> DayReport:
	var report := DayReport.new()
	report.day = day
	report.money_start = money + _materials_today + _investments_today - _other_today
	report.other = _other_today
	_other_today = 0
	report.materials = _materials_today
	report.investments = _investments_today
	_materials_today = 0
	_investments_today = 0
	report.rejected_today = production.rejected.size() - _rejected_seen
	_rejected_seen = production.rejected.size()

	var capacity_left := delivery_capacity if delivery_capacity >= 0 else 2147483647
	for order: OrderState in accepted.duplicate():
		var wanted := mini(order.remaining(), capacity_left)
		var count := production.take_finished(order.definition.product_id, wanted)
		capacity_left -= count
		if count > 0:
			order.delivered += count
			var income := count * order.definition.unit_price
			report.deliveries.append(DayReport.Delivery.new(order.definition, count, income))
			report.income += income
			_change_money(income)
		if order.is_complete():
			accepted.erase(order)
			completed.append(order)
			report.completed_orders.append(order.definition)
		elif order.definition.due_day <= day:
			accepted.erase(order)
			failed.append(order)
			report.failed_orders.append(order.definition)

	report.wages = daily_wages(workers)
	_change_money(-report.wages)

	if _data.config.debt_installments.has(day):
		report.installment = _data.config.debt_installments[day]
		if money >= report.installment:
			report.installment_paid = true
			_change_money(-report.installment)

	offers.clear()
	report.money_end = money
	offers_changed.emit()
	orders_changed.emit()
	if report.installment > 0 and not report.installment_paid:
		bankrupt.emit(report)
	return report


func _change_money(amount: int) -> void:
	if amount == 0:
		return
	money += amount
	money_changed.emit(money)


static func _by_due_day(a: OrderState, b: OrderState) -> bool:
	return a.definition.due_day < b.definition.due_day
