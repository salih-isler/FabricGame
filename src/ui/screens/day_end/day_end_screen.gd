class_name DayEndScreen
extends Control
## Gün sonu fişi: teslimatlar, gelir, giderler, kaçan siparişler, hatalı ürünler, günün sonucu
## ve kasa.
## "Sonraki gün" ile ertesi sabaha geçer. Oyun bittiyse açılmaz (oyun sonu ekranı açılır).

const LINE_FONT_SIZE := 17
const GOOD_COLOR := UiPalette.GOOD
const BAD_COLOR := UiPalette.BAD
const MAX_LINES_HEIGHT := 330.0
## Bundan uzun satırlar noktasız ve iki satıra bölünür.
const LONG_LINE := 40

## Verilirse rapor pencere sırasına girer (önce hikaye kartı cevaplanır).
var popups: PopupQueue
## Pencere sırasıyla açılırken rapordan önce beklenecek süre (saniye).
var open_delay := 0.0
var _session: GameSession

@onready var _title: Label = %Title
@onready var _lines: VBoxContainer = %Lines
@onready var _money_value: Label = %MoneyValue
@onready var _net_value: Label = %NetValue
@onready var _next_day_button: Button = %NextDayButton


func _ready() -> void:
	_next_day_button.pressed.connect(_on_next_day_button_pressed)
	UiKit.fit_scroll(%Scroll, _lines, MAX_LINES_HEIGHT)


func bind(session: GameSession) -> void:
	_session = session
	_session.day_closed.connect(_on_day_closed)
	_session.time.phase_changed.connect(_on_phase_changed)
	_session.story.event_queued.connect(_refresh_button.unbind(1))
	_session.story.event_resolved.connect(_refresh_button.unbind(2))
	if _session.time.phase == TimeSystem.Phase.DAY_END and not _session.is_over:
		# Kayıttan gün sonunda dönüldüyse rapor yoktur; kasa ile kısa bir özet gösterilir.
		var report := _session.last_report
		if report == null:
			report = DayReport.new()
			report.day = _session.time.day
			report.money_end = _session.economy.money
		show_report(report)
	else:
		hide()


func show_report(report: DayReport) -> void:
	_title.text = "%d. gün bitti" % report.day
	UiKit.clear(_lines)
	for index in report.export_payments.size():
		_add_line(
			"İhracat tahsilatı: %s" % report.export_payment_customers[index],
			UiFormat.signed_money(report.export_payments[index].income),
			GOOD_COLOR
		)
	for delivery in report.deliveries:
		var product := _session.data.products[delivery.order.product_id]
		if delivery.order.is_export():
			_add_line(
				(
					"Sevk edildi: %s · %d %s (ödeme yolda)"
					% [delivery.order.customer, delivery.count, product.display_name]
				),
				"",
				UiPalette.LINK
			)
			continue
		_add_line(
			"Teslim: %s · %d %s" % [delivery.order.customer, delivery.count, product.display_name],
			UiFormat.signed_money(delivery.income),
			GOOD_COLOR
		)
	if report.deliveries.is_empty():
		_add_line("Bugün sipariş teslimatı yok", "", UiPalette.INK)
	if report.retail_income > 0:
		_add_line(
			"Mağaza satışı: %s" % _counts_text(report.retail_sold),
			UiFormat.signed_money(report.retail_income),
			GOOD_COLOR
		)
	if not report.retail_missed.is_empty():
		_add_line("Mağazada bulamayan: %s" % _counts_text(report.retail_missed), "", BAD_COLOR)
	_add_line("Maaşlar", UiFormat.signed_money(-report.wages), UiPalette.INK)
	_add_line("Malzeme", UiFormat.signed_money(-report.materials), UiPalette.INK)
	if report.other != 0:
		_add_line("Diğer (olaylar)", UiFormat.signed_money(report.other), UiPalette.INK)
	if report.investments > 0:
		_add_line("Yatırım", UiFormat.signed_money(-report.investments), UiPalette.INK)
	if report.loan_taken > 0:
		_add_line("Çekilen kredi", UiFormat.signed_money(report.loan_taken), UiPalette.INK)
	if report.emergency_loan > 0:
		_add_line(
			"Acil kredi (para yetmedi)", UiFormat.signed_money(report.emergency_loan), BAD_COLOR
		)
	if report.loan_payment > 0:
		_add_line("Kredi taksiti", UiFormat.signed_money(-report.loan_payment), UiPalette.INK)
	if report.installment > 0:
		if report.installment_paid:
			_add_line("Borç taksiti", UiFormat.signed_money(-report.installment), UiPalette.INK)
		else:
			_add_line("Borç taksiti ödenemedi!", UiFormat.money(report.installment), BAD_COLOR)
	for order in report.completed_orders:
		_add_line("Tamamlandı: %s" % order.customer, "", GOOD_COLOR)
	for order in report.failed_orders:
		_add_line("Kaçan sipariş: %s" % order.customer, "", BAD_COLOR)
	if report.rejected_today > 0:
		_add_line("Hatalı ürün", str(report.rejected_today), BAD_COLOR)
	_net_value.text = UiFormat.signed_money(report.net())
	_net_value.add_theme_color_override(
		"font_color", GOOD_COLOR if report.net() >= 0 else BAD_COLOR
	)
	_money_value.text = UiFormat.money(report.money_end)
	_refresh_button()
	UiAnim.open(self)


## "6 Sandalye, 2 Masa" gibi.
func _counts_text(counts: Dictionary[StringName, int]) -> String:
	var parts: Array[String] = []
	for product_id in IdSort.sorted(counts.keys()):
		var product := _session.data.products.get(product_id) as ProductDef
		var name := product.display_name if product != null else String(product_id)
		parts.append("%d %s" % [counts[product_id], name])
	return ", ".join(parts)


func _add_line(text: String, value: String, color: Color) -> void:
	var row := UiKit.row(6)
	var is_long := text.length() > LONG_LINE
	var left := UiKit.paragraph(text, &"", color) if is_long else UiKit.label(text, &"", color)
	left.add_theme_font_size_override("font_size", LINE_FONT_SIZE)
	row.add_child(left)
	if value != "":
		if not is_long:
			row.add_child(DotLeader.new())
		var right := UiKit.label(value, &"StrongLabel", color)
		right.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(right)
		# Uzun fişte tutar kaydırma çubuğuna yapışmasın.
		row.add_child(Control.new())
	_lines.add_child(row)


func _on_day_closed(report: DayReport) -> void:
	if report.bankrupt:
		return
	if popups == null:
		show_report(report)
		return
	# Kamyonun yüklenip gidişi görünsün diye rapor biraz bekler.
	if open_delay > 0.0:
		await get_tree().create_timer(open_delay).timeout
	popups.request(self, _show_if_day_end.bind(report), PopupQueue.PRIORITY_DAY_END)


## Sırası geldiğinde hâlâ gün sonundaysa (oyun bitmediyse) rapor açılır.
func _show_if_day_end(report: DayReport) -> void:
	if _session.time.phase == TimeSystem.Phase.DAY_END and not _session.is_over:
		show_report(report)


func _on_phase_changed(phase: TimeSystem.Phase) -> void:
	if phase != TimeSystem.Phase.DAY_END:
		UiAnim.close(self)


func _refresh_button() -> void:
	_next_day_button.disabled = _session.story.has_pending()


func _on_next_day_button_pressed() -> void:
	if _session.advance_day():
		UiAnim.close(self)
