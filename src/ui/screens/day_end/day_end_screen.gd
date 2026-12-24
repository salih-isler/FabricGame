class_name DayEndScreen
extends Control
## Gün sonu ekranı: teslimatlar, gelir, giderler, kaçan siparişler, hatalı ürünler, kasa.
## "Sonraki gün" ile ertesi sabaha geçer. Oyun bittiyse açılmaz (oyun sonu ekranı açılır).

const LINE_FONT_SIZE := 18
const GOOD_COLOR := Color(0.55, 0.9, 0.55)
const BAD_COLOR := Color(1.0, 0.55, 0.45)

var _session: GameSession

@onready var _title: Label = %Title
@onready var _lines: VBoxContainer = %Lines
@onready var _money_value: Label = %MoneyValue
@onready var _next_day_button: Button = %NextDayButton


func _ready() -> void:
	_next_day_button.pressed.connect(_on_next_day_button_pressed)


func bind(session: GameSession) -> void:
	_session = session
	_session.day_closed.connect(_on_day_closed)
	visible = _session.time.phase == TimeSystem.Phase.DAY_END and not _session.is_over


func show_report(report: DayReport) -> void:
	_title.text = "%d. gün bitti" % report.day
	for child in _lines.get_children():
		child.queue_free()
	for delivery in report.deliveries:
		var product := _session.data.products[delivery.order.product_id]
		_add_line(
			"Teslim: %s · %d %s" % [delivery.order.customer, delivery.count, product.display_name],
			UiFormat.signed_money(delivery.income),
			GOOD_COLOR
		)
	if report.deliveries.is_empty():
		_add_line("Bugün teslimat yok", "", Color.WHITE)
	_add_line("Maaşlar", UiFormat.signed_money(-report.wages), Color.WHITE)
	_add_line("Malzeme", UiFormat.signed_money(-report.materials), Color.WHITE)
	if report.investments > 0:
		_add_line("Yatırım", UiFormat.signed_money(-report.investments), Color.WHITE)
	if report.installment > 0:
		if report.installment_paid:
			_add_line("Borç taksiti", UiFormat.signed_money(-report.installment), Color.WHITE)
		else:
			_add_line("Borç taksiti ödenemedi!", UiFormat.money(report.installment), BAD_COLOR)
	for order in report.completed_orders:
		_add_line("Tamamlandı: %s" % order.customer, "", GOOD_COLOR)
	for order in report.failed_orders:
		_add_line("Kaçan sipariş: %s" % order.customer, "", BAD_COLOR)
	if report.rejected_today > 0:
		_add_line("Hatalı ürün", str(report.rejected_today), BAD_COLOR)
	_add_line(
		"Günün sonucu",
		UiFormat.signed_money(report.net()),
		GOOD_COLOR if report.net() >= 0 else BAD_COLOR
	)
	_money_value.text = UiFormat.money(report.money_end)
	show()


func _add_line(text: String, value: String, color: Color) -> void:
	var row := HBoxContainer.new()
	var left := Label.new()
	left.text = text
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_font_size_override("font_size", LINE_FONT_SIZE)
	left.add_theme_color_override("font_color", color)
	var right := Label.new()
	right.text = value
	right.add_theme_font_size_override("font_size", LINE_FONT_SIZE)
	right.add_theme_color_override("font_color", color)
	row.add_child(left)
	row.add_child(right)
	_lines.add_child(row)


func _on_day_closed(report: DayReport) -> void:
	if _session.is_over or (report.installment > 0 and not report.installment_paid):
		return
	show_report(report)


func _on_next_day_button_pressed() -> void:
	hide()
	_session.time.next_day()
