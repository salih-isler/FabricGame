class_name BankSystem
extends RefCounted
## Banka kredileri. Oyuncu istediği zaman kredi çeker; her kredi vadesi boyunca her gün eşit
## taksitle (faiziyle) geri ödenir. Gün sonunda maaş ve taksitlere para yetmezse banka, kredi
## sınırı elveriyorsa eksik kadar otomatik (daha yüksek faizli) acil kredi verir; elvermiyorsa
## fabrika iflas eder. Toplam borç büyüme aşamasına göre sınırlıdır.

signal loans_changed

## Acil kredi bu tutarın katlarına yuvarlanır.
const EMERGENCY_ROUNDING := 1000


class Loan:
	extends RefCounted
	var principal: int
	var remaining: int
	var daily_payment: int
	var emergency := false

	func to_dict() -> Dictionary:
		return {
			"principal": principal,
			"remaining": remaining,
			"daily": daily_payment,
			"emergency": emergency,
		}

	static func from_dict(raw: Dictionary) -> Loan:
		var loan := Loan.new()
		loan.principal = int(raw.get("principal", 0))
		loan.remaining = int(raw.get("remaining", 0))
		loan.daily_payment = int(raw.get("daily", 0))
		loan.emergency = raw.get("emergency", false) == true
		return loan


var loans: Array[Loan] = []
var _config: GameConfig


func _init(data: GameData) -> void:
	_config = data.config


## Kalan toplam geri ödeme (faiz dahil).
func debt() -> int:
	var total := 0
	for loan in loans:
		total += loan.remaining
	return total


## Bu aşamada toplam borç en fazla bu kadar olabilir.
func limit(stage: int) -> int:
	if _config.bank_limit_by_stage.is_empty():
		return 0
	return _config.bank_limit_by_stage[clampi(stage - 1, 0, _config.bank_limit_by_stage.size() - 1)]


## Bugün ödenecek toplam taksit.
func daily_due() -> int:
	var total := 0
	for loan in loans:
		total += mini(loan.daily_payment, loan.remaining)
	return total


## Bu tutar çekilirse geri ödenecek toplam.
func repayment(amount: int, emergency: bool = false) -> int:
	var rate := _config.bank_emergency_interest if emergency else _config.bank_interest
	# Ondalık hatası olmasın diye kuruşa yuvarlanır (25.000 × 1,12 = 28.000, 28.001 değil).
	return roundi(amount * (1.0 + rate))


func can_borrow(amount: int, stage: int, emergency: bool = false) -> bool:
	return amount > 0 and debt() + repayment(amount, emergency) <= limit(stage)


## Kredi açar; parayı kasaya koymak çağıranın işidir. Açılamazsa null.
func borrow(amount: int, stage: int, emergency: bool = false) -> Loan:
	if not can_borrow(amount, stage, emergency):
		return null
	var loan := Loan.new()
	loan.principal = amount
	loan.remaining = repayment(amount, emergency)
	loan.daily_payment = ceili(loan.remaining / float(_config.bank_term_days))
	loan.emergency = emergency
	loans.append(loan)
	loans_changed.emit()
	return loan


## Eksik tutarı karşılayacak acil kredi miktarı (yuvarlanmış).
static func emergency_amount(shortfall: int) -> int:
	return ceili(shortfall / float(EMERGENCY_ROUNDING)) * EMERGENCY_ROUNDING


## Günün taksitlerini düşer ve biten kredileri kapatır; ödenen toplamı döndürür.
## skip: bugün açılan acil kredi (ilk taksiti yarın başlar).
func pay_day(skip: Loan = null) -> int:
	var paid := 0
	for loan in loans.duplicate():
		if loan == skip:
			continue
		var payment := mini(loan.daily_payment, loan.remaining)
		loan.remaining -= payment
		paid += payment
		if loan.remaining <= 0:
			loans.erase(loan)
	if paid > 0:
		loans_changed.emit()
	return paid
