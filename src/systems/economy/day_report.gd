class_name DayReport
extends RefCounted
## Bir günün kapanış raporu: gelir, giderler, teslimatlar, kaçan siparişler ve taksit.


## Tek bir teslimat satırı.
class Delivery:
	var order: OrderDef
	var count: int
	var income: int

	func _init(p_order: OrderDef, p_count: int, p_income: int) -> void:
		order = p_order
		count = p_count
		income = p_income


var day: int
var money_start: int
var income: int = 0
var wages: int = 0
var materials: int = 0
var investments: int = 0
## Hikaye seçimlerinden gelen artı/eksi para.
var other: int = 0
var installment: int = 0
var installment_paid := false
var deliveries: Array[Delivery] = []
var completed_orders: Array[OrderDef] = []
var failed_orders: Array[OrderDef] = []
var rejected_today: int = 0
## Bugün gelen ihracat ödemeleri (tutar income alanında) ve müşterileri.
var export_payments: Array[Delivery] = []
var export_payment_customers: Array[String] = []
var reputation: int = 50
var money_end: int


func expenses() -> int:
	return wages + materials + investments + (installment if installment_paid else 0)


func net() -> int:
	return income + other - expenses()
