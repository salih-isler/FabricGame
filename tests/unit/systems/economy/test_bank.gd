extends GutTest
## Banka: kredi çekme, günlük taksit, acil kredi, iflas; kasa hiçbir zaman eksiye inmez.

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_data.config.debt_installments = {}
	_data.config.story_enabled = false
	_session = GameSession.new(5, _data)


func _end_day() -> void:
	_session.time.start_workday()
	while _session.time.phase == TimeSystem.Phase.WORKDAY:
		_session.tick_minute()


func test_take_loan_adds_money_and_debt() -> void:
	var before := _session.economy.money
	assert_true(_session.take_loan(10000))
	assert_eq(_session.economy.money, before + 10000)
	assert_eq(_session.bank.debt(), roundi(10000 * (1.0 + _data.config.bank_interest)))
	assert_eq(_session.bank.repayment(25000), roundi(25000 * (1.0 + _data.config.bank_interest)))


func test_loan_limit_by_stage() -> void:
	var limit := _session.bank.limit(1)
	assert_eq(limit, _data.config.bank_limit_by_stage[0])
	assert_false(_session.take_loan(limit), "Faiziyle sınırı aşar")
	assert_gt(_session.bank.limit(2), limit, "Büyüyünce sınır artar")


func test_daily_payments_repay_loan() -> void:
	_session.economy.money = 100000
	_session.take_loan(10000)
	var total := _session.bank.debt()
	var paid := 0
	for day in _data.config.bank_term_days:
		_end_day()
		paid += _session.last_report.loan_payment
		_session.advance_day()
	assert_eq(paid, total)
	assert_eq(_session.bank.debt(), 0)
	assert_true(_session.bank.loans.is_empty())


func test_materials_need_cash() -> void:
	_session.economy.money = 300
	assert_false(_session.can_release(&"chair"), "Kasa malzemeye yetmezse üretim olmaz")
	_session.economy.money = 400
	assert_true(_session.can_release(&"chair"))


func test_emergency_loan_covers_wages() -> void:
	_session.economy.money = 1000
	_end_day()
	var report := _session.last_report
	assert_false(report.bankrupt)
	assert_gt(report.emergency_loan, 0)
	assert_gte(_session.economy.money, 0, "Kasa eksiye inmez")
	assert_true(_session.bank.loans[0].emergency)
	assert_eq(report.loan_payment, 0, "Acil kredinin ilk taksiti yarın")


func test_bankrupt_when_bank_says_no() -> void:
	_data.config.bank_limit_by_stage.assign([0])
	_session.economy.money = 1000
	watch_signals(_session)
	_end_day()
	assert_true(_session.last_report.bankrupt)
	assert_true(_session.is_over)
	assert_eq(_session.ending_id, GameSession.ENDING_BANKRUPT)
	assert_eq(_session.economy.money, 1000, "Ödenemeyen yükümlülük kasadan düşülmez")


func test_installment_paid_with_emergency_loan() -> void:
	_data.config.debt_installments = {1: 5000}
	_session.economy.money = 2000
	_end_day()
	var report := _session.last_report
	assert_true(report.installment_paid)
	assert_gt(report.emergency_loan, 0)
	assert_eq(report.money_end - report.money_start, report.net())


func test_loans_are_saved() -> void:
	_session.take_loan(10000)
	var restored := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(_session))), _data
	)
	assert_eq(restored.bank.debt(), _session.bank.debt())
	assert_eq(restored.bank.daily_due(), _session.bank.daily_due())
