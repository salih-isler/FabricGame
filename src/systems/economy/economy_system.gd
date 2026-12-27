class_name EconomySystem
extends RefCounted
## Para, sipariş teklifleri ve kabul edilen siparişler. Gün sonunda biten ürünleri
## siparişlere teslim eder, maaşları öder, borç taksitini keser ve rapor üretir.
## İtibar (görev 3–4): tamamlanan sipariş yükseltir, kaçan sipariş düşürür; teklif sayısını etkiler.
## İhracat (görev 4.4, 4.5): teslim edilen ihracat ürünlerinin parası nakliye süresi sonunda, o
## günün kuruyla ve gümrük düşülerek gelir; kurlar her gün dalgalanır.

signal money_changed(money: int)
signal offers_changed
signal orders_changed
## Borç taksiti ödenemedi; oyun biter.
signal bankrupt(report: DayReport)
signal markets_changed
signal reputation_changed(reputation: int)

const REPUTATION_MIN := 0
const REPUTATION_MAX := 100
const REPUTATION_COMPLETED := 3
const REPUTATION_FAILED := -8


## Yolda olan ihracat ödemesi.
class Receivable:
	var customer: String
	var market_id: StringName
	var foreign_amount: float
	var due_day: int


var money: int
## Bugün kabul edilebilecek teklifler.
var offers: Array[OrderDef] = []
## Kabul edilmiş, henüz tamamlanmamış siparişler (teslim gününe göre sıralı).
var accepted: Array[OrderState] = []
var completed: Array[OrderState] = []
var failed: Array[OrderState] = []
## Pazar kimliği → 1 birim yabancı paranın ₺ karşılığı.
var rates: Dictionary[StringName, float] = {}
## Fuara katılıp açılmış pazarlar.
var open_markets: Array[StringName] = []
var receivables: Array[Receivable] = []
var reputation: int = 50
## Üretilmiş siparişler dahil bilinen bütün siparişler (kayıttan geri yükleme için).
var known_orders: Dictionary[StringName, OrderDef] = {}
var rng := RandomNumberGenerator.new()
var _data: GameData
var _materials_today := 0
var _investments_today := 0
var _other_today := 0
var _retail_today := 0
var _loans_today := 0
var _rejected_seen := 0


func _init(data: GameData) -> void:
	_data = data
	money = data.config.starting_money
	for market in data.market_list():
		rates[market.id] = market.start_rate
	for order_id in data.orders:
		known_orders[order_id] = data.orders[order_id]


## Sabah: o günün tekliflerini açar (koşulu tutanlar). Dünden kalan teklifler düşer.
func open_day(day: int, context: StoryContext = null) -> void:
	if context == null:
		context = StoryContext.new()
		context.money = money
	offers.clear()
	for order in _data.orders_offered_on(day):
		if order.requirements.is_met(context):
			offers.append(order)
	offers_changed.emit()


## Üretilen teklifleri bugünün tekliflerine ekler.
func add_offers(orders: Array[OrderDef]) -> void:
	for order in orders:
		known_orders[order.id] = order
		offers.append(order)
	offers_changed.emit()


func is_market_open(market_id: StringName) -> bool:
	return market_id in open_markets


func open_market(market_id: StringName) -> void:
	if market_id not in open_markets:
		open_markets.append(market_id)
		markets_changed.emit()


## Kurları bir gün ilerletir (rastgele yürüyüş).
func move_rates() -> void:
	for market in _data.market_list():
		var change := rng.randf_range(-market.volatility, market.volatility * 1.1)
		rates[market.id] = maxf(0.001, rates[market.id] * (1.0 + change))
	markets_changed.emit()


## İhracat siparişinin bugünkü kurla ₺ karşılığı (birim, gümrük düşülmüş).
func export_unit_value(order: OrderDef) -> int:
	if not order.is_export():
		return order.unit_price
	var market := _data.markets[order.market_id]
	return roundi(order.foreign_unit_price * rates[order.market_id] * (1.0 - market.customs))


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


## Teklifi bugünün listesinden kaldırır. Cezası yoktur; cevapsız teklif de gün sonunda düşer.
func reject(order_id: StringName) -> bool:
	for offer in offers:
		if offer.id == order_id:
			offers.erase(offer)
			offers_changed.emit()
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
## Mağazada yapılan satış: para hemen kasaya girer, gün sonu raporunda ayrı satırdır.
func record_retail_sale(amount: int) -> void:
	_change_money(amount)
	_retail_today += amount


## Oyuncunun çektiği kredi: para kasaya girer, gün sonu raporunda ayrı satırdır.
func receive_loan(amount: int) -> void:
	_change_money(amount)
	_loans_today += amount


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


## Gün sonu: teslimat, maaş, taksit, süresi geçen siparişler ve rapor.
## delivery_capacity: o gün en fazla kaç ürün teslim edilebilir (negatifse sınırsız).
## payroll: günün toplam maaş ve yan hak gideri.
## bank verilirse kredi taksitleri ödenir; para yetmezse sınır elverdikçe acil kredi açılır.
func close_day(
	day: int,
	production: ProductionSystem,
	payroll: int,
	delivery_capacity: int = -1,
	bank: BankSystem = null,
	stage: int = 1
) -> DayReport:
	var report := DayReport.new()
	report.day = day
	report.money_start = (
		money + _materials_today + _investments_today - _other_today - _retail_today - _loans_today
	)
	report.loan_taken = _loans_today
	_loans_today = 0
	report.other = _other_today
	_other_today = 0
	report.retail_income = _retail_today
	_retail_today = 0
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
			if order.definition.is_export():
				# İhracatın parası nakliye süresi sonunda, o günün kuruyla gelir.
				_ship_export(order.definition, count, day)
				report.deliveries.append(DayReport.Delivery.new(order.definition, count, 0))
			else:
				var income := count * order.definition.unit_price
				report.deliveries.append(DayReport.Delivery.new(order.definition, count, income))
				report.income += income
				_change_money(income)
		if order.is_complete():
			accepted.erase(order)
			completed.append(order)
			report.completed_orders.append(order.definition)
			_change_reputation(REPUTATION_COMPLETED)
		elif order.definition.due_day <= day:
			accepted.erase(order)
			failed.append(order)
			report.failed_orders.append(order.definition)
			_change_reputation(REPUTATION_FAILED)

	for receivable in receivables.duplicate():
		if receivable.due_day <= day:
			receivables.erase(receivable)
			var market := _data.markets[receivable.market_id]
			var amount := roundi(
				receivable.foreign_amount * rates[receivable.market_id] * (1.0 - market.customs)
			)
			report.export_payments.append(DayReport.Delivery.new(null, 0, amount))
			report.export_payment_customers.append(receivable.customer)
			report.income += amount
			_change_money(amount)
	report.reputation = reputation
	report.wages = payroll
	report.installment = _data.config.debt_installments.get(day, 0)
	_pay_obligations(report, bank, stage)

	offers.clear()
	report.money_end = money
	offers_changed.emit()
	orders_changed.emit()
	if report.bankrupt:
		bankrupt.emit(report)
	return report


## Maaş, kredi taksitleri ve borç taksidi. Kasa yetmezse acil kredi denenir; o da olmazsa
## hiçbiri ödenmez ve rapor iflas olarak işaretlenir. Kasa hiçbir zaman eksiye inmez.
func _pay_obligations(report: DayReport, bank: BankSystem, stage: int) -> void:
	var loan_due := bank.daily_due() if bank != null else 0
	var total_due := report.wages + loan_due + report.installment
	var new_loan: BankSystem.Loan = null
	if money < total_due and bank != null:
		var amount := BankSystem.emergency_amount(total_due - money)
		new_loan = bank.borrow(amount, stage, true)
		if new_loan != null:
			report.emergency_loan = amount
			_change_money(amount)
	if money < total_due:
		report.bankrupt = true
		return
	_change_money(-report.wages)
	if bank != null:
		report.loan_payment = bank.pay_day(new_loan)
		_change_money(-report.loan_payment)
	if report.installment > 0:
		report.installment_paid = true
		_change_money(-report.installment)


## İhracat sevkiyatı: ödeme nakliye süresi (ve olası gecikme) sonunda gelir.
func _ship_export(order: OrderDef, count: int, day: int) -> void:
	var market := _data.markets[order.market_id]
	var receivable := Receivable.new()
	receivable.customer = order.customer
	receivable.market_id = order.market_id
	receivable.foreign_amount = order.foreign_unit_price * count
	receivable.due_day = day + market.shipping_days
	if rng.randf() < market.payment_risk:
		receivable.due_day += market.delay_days
	receivables.append(receivable)


func change_reputation(amount: int) -> void:
	_change_reputation(amount)


func _change_reputation(amount: int) -> void:
	reputation = clampi(reputation + amount, REPUTATION_MIN, REPUTATION_MAX)
	reputation_changed.emit(reputation)


func _change_money(amount: int) -> void:
	if amount == 0:
		return
	money += amount
	money_changed.emit(money)


static func _by_due_day(a: OrderState, b: OrderState) -> bool:
	return a.definition.due_day < b.definition.due_day
