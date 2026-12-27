class_name BankDialog
extends Control
## Hesap cüzdanı: borç, taksit ve kalan sınır; açık krediler; kredi çekme fişleri.

const VOUCHER_SIZE := Vector2(0, 148)
const DISABLED_ALPHA := 0.45

var _session: GameSession

@onready var _loans: VBoxContainer = %Loans
@onready var _options: HBoxContainer = %Options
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
	%DebtValue.text = UiFormat.money(bank.debt())
	%DailyValue.text = UiFormat.money(bank.daily_due())
	%RoomValue.text = UiFormat.money(room)
	%LimitBar.max_value = maxi(1, bank.limit(stage))
	%LimitBar.value = bank.debt()
	%LimitText.text = ("Kredi sınırı %s, %d. aşamada" % [UiFormat.money(bank.limit(stage)), stage])
	UiKit.clear(_loans)
	for loan in bank.loans:
		_loans.add_child(_loan_line(loan))
	UiKit.clear(_options)
	for amount in _session.data.config.bank_loan_options:
		var voucher := _voucher(amount)
		voucher.disabled = _session.is_over or not bank.can_borrow(amount, stage)
		voucher.get_node("Content").modulate.a = DISABLED_ALPHA if voucher.disabled else 1.0
		_options.add_child(voucher)


func _loan_line(loan: BankSystem.Loan) -> Control:
	var color := UiPalette.BAD if loan.emergency else UiPalette.INK
	var line := UiKit.row(6)
	var title := "%s kredi" % UiFormat.money(loan.principal)
	line.add_child(UiKit.label("Acil: " + title if loan.emergency else title, &"", color))
	line.add_child(DotLeader.new())
	line.add_child(UiKit.label("kalan %s" % UiFormat.money(loan.remaining), &"StrongLabel", color))
	line.add_child(UiKit.label("günde %s" % UiFormat.money(loan.daily_payment), &"NoteLabel"))
	return line


## Kredi fişi: bütünü düğmedir; altındaki yeşil şerit ne yapacağını söyler.
func _voucher(amount: int) -> Button:
	var days := _session.data.config.bank_term_days
	var total := _session.bank.repayment(amount)
	var button := UiKit.button("", "", &"ChoiceButton", VOUCHER_SIZE)
	button.name = "Loan%d" % amount
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_on_loan_pressed.bind(amount))
	var content := UiKit.column(1)
	content.name = "Content"
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	button.add_child(content)
	var figure := UiKit.label(UiFormat.money(amount), &"FigureLabel")
	figure.add_theme_font_size_override("font_size", 30)
	var daily := "%d gün, günde %s" % [days, UiFormat.money(ceili(total / float(days)))]
	var lines: Array[Label] = [
		figure,
		UiKit.label(daily, &"NoteLabel"),
		UiKit.label("geri ödeme %s" % UiFormat.money(total), &"NoteLabel"),
	]
	for line in lines:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(line)
	var strip := UiKit.label("Kredi çek", &"StrongLabel", Color.WHITE)
	strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var green := StyleBoxFlat.new()
	green.bg_color = UiPalette.GOOD
	green.set_corner_radius_all(3)
	strip.add_theme_stylebox_override("normal", green)
	content.add_child(strip)
	return button


func _on_loan_pressed(amount: int) -> void:
	if _session.take_loan(amount):
		Game.notify("Kredi çekildi: %s" % UiFormat.money(amount))
