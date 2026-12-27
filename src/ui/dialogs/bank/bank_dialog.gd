class_name BankDialog
extends Control
## Banka: toplam borç, bugünkü taksit, kredi sınırı, açık krediler ve kredi çekme seçenekleri.

const OPTION_FONT_SIZE := 17
const LOAN_FONT_SIZE := 15
const EMERGENCY_COLOR := Color(0.95, 0.55, 0.45)

var _session: GameSession

@onready var _summary: Label = %Summary
@onready var _loans: VBoxContainer = %Loans
@onready var _options: VBoxContainer = %Options
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_close_button.pressed.connect(UiAnim.close.bind(self))


func bind(session: GameSession) -> void:
	_session = session
	session.bank.loans_changed.connect(_refresh)
	session.economy.money_changed.connect(_refresh.unbind(1))
	session.stage_advanced.connect(_refresh.unbind(1))


func open() -> void:
	_refresh()
	UiAnim.open(self)


func _refresh() -> void:
	if _session == null:
		return
	var bank := _session.bank
	var stage := _session.facility.stage
	var room := maxi(0, bank.limit(stage) - bank.debt())
	_summary.text = (
		"Toplam borç: %s · Günlük taksit: %s\nKredi sınırı: %s (kalan %s)"
		% [
			UiFormat.money(bank.debt()),
			UiFormat.money(bank.daily_due()),
			UiFormat.money(bank.limit(stage)),
			UiFormat.money(room),
		]
	)
	_clear(_loans)
	for loan in bank.loans:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", LOAN_FONT_SIZE)
		label.text = (
			"%s%s kredi · kalan %s · günde %s"
			% [
				"Acil · " if loan.emergency else "",
				UiFormat.money(loan.principal),
				UiFormat.money(loan.remaining),
				UiFormat.money(loan.daily_payment),
			]
		)
		if loan.emergency:
			label.add_theme_color_override("font_color", EMERGENCY_COLOR)
		_loans.add_child(label)
	_clear(_options)
	var days := _session.data.config.bank_term_days
	for amount in _session.data.config.bank_loan_options:
		var total := bank.repayment(amount)
		var button := Button.new()
		button.name = "Loan%d" % amount
		button.theme_type_variation = &"ConfirmButton"
		button.custom_minimum_size = Vector2(0, 52)
		button.add_theme_font_size_override("font_size", OPTION_FONT_SIZE)
		button.text = (
			"%s çek · geri ödeme %s (%d gün × %s)"
			% [
				UiFormat.money(amount),
				UiFormat.money(total),
				days,
				UiFormat.money(ceili(total / float(days))),
			]
		)
		button.disabled = _session.is_over or not bank.can_borrow(amount, stage)
		button.pressed.connect(_on_loan_pressed.bind(amount))
		_options.add_child(button)


func _on_loan_pressed(amount: int) -> void:
	if _session.take_loan(amount):
		Game.notify("Kredi çekildi: %s" % UiFormat.money(amount))


static func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
