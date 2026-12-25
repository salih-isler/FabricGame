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
## Mağaza satışları (gün içinde kasaya girdi).
var retail_income: int = 0
var retail_sold: Dictionary[StringName, int] = {}
var retail_missed: Dictionary[StringName, int] = {}
var wages: int = 0
var materials: int = 0
var investments: int = 0
## Hikaye seçimlerinden gelen artı/eksi para.
var other: int = 0
var installment: int = 0
var installment_paid := false
## Kredi: oyuncunun gün içinde çektiği, gün sonunda otomatik açılan acil kredi, ödenen taksitler.
var loan_taken: int = 0
var emergency_loan: int = 0
var loan_payment: int = 0
## Gün sonu yükümlülükleri ödenemedi: oyun biter.
var bankrupt := false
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
	var paid_wages := 0 if bankrupt else wages
	return (
		paid_wages
		+ materials
		+ investments
		+ loan_payment
		+ (installment if installment_paid else 0)
	)


func net() -> int:
	return income + retail_income + other + loan_taken + emergency_loan - expenses()
