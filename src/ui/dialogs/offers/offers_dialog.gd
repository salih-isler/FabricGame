class_name OffersDialog
extends Control
## Günün sipariş teklifleri: her teklif koparılabilir bir fiştir. Solda ürün, müşteri ve şartlar;
## koçanda tutar, "Reddet" ve "Kabul et".
## Sabah teklif varsa kendiliğinden açılır.

const STUB_WIDTH := 296.0
const PICTURE_SIZE := Vector2(96, 100)
const MAX_LIST_HEIGHT := 500.0

## Verilirse sabah kendiliğinden açılış pencere sırasına girer.
var popups: PopupQueue
var _session: GameSession

@onready var _cards: VBoxContainer = %Cards
@onready var _close_button: Button = %CloseButton
@onready var _empty_label: Label = %EmptyLabel


func _ready() -> void:
	_close_button.pressed.connect(func() -> void: UiAnim.close(self))
	UiKit.fit_scroll(%Scroll, _cards, MAX_LIST_HEIGHT)


func bind(session: GameSession) -> void:
	_session = session
	session.economy.offers_changed.connect(_refresh)
	session.time.phase_changed.connect(_on_phase_changed)
	_refresh()
	if not session.economy.offers.is_empty() and session.time.phase == TimeSystem.Phase.MORNING:
		_auto_open()


func open() -> void:
	UiAnim.open(self)
	_refresh()


func _refresh() -> void:
	UiKit.clear(_cards)
	for offer in _session.economy.offers:
		_cards.add_child(_make_card(offer))
	_empty_label.visible = _session.economy.offers.is_empty()
	if visible and _session.economy.offers.is_empty():
		UiAnim.close(self)


func _make_card(offer: OrderDef) -> Control:
	var product := _session.data.products[offer.product_id]
	var ticket := TicketPanel.new()
	ticket.name = String(offer.id).to_pascal_case()
	ticket.stub_width = STUB_WIDTH
	var row := UiKit.row(14)
	ticket.add_child(row)
	row.add_child(SpritePicture.of_product(product.id, PICTURE_SIZE))
	var texts := UiKit.column(4)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(texts)
	texts.add_child(UiKit.paragraph(offer.customer, &"HeadLabel"))
	texts.add_child(UiKit.paragraph(offer.description, &"NoteLabel"))
	var facts := HFlowContainer.new()
	facts.add_theme_constant_override("h_separation", 16)
	texts.add_child(facts)
	var amount := "%d %s" % [offer.quantity, product.display_name]
	facts.add_child(UiKit.fact("box", amount, UiPalette.INK))
	facts.add_child(UiKit.fact("calendar", "son gün %d" % offer.due_day, UiPalette.INK))
	if offer.is_export():
		var market := _session.data.markets[offer.market_id]
		facts.add_child(UiKit.fact("world", market.display_name, UiPalette.INK))
		facts.add_child(UiKit.fact("truck", "%d gün nakliye" % market.shipping_days, UiPalette.INK))
	row.add_child(_make_stub(offer))
	return ticket


## Koçan: toplam tutar, birim fiyat ve iki düğme.
func _make_stub(offer: OrderDef) -> Control:
	var stub := UiKit.column(0)
	stub.custom_minimum_size = Vector2(STUB_WIDTH - 24.0, 0)
	stub.alignment = BoxContainer.ALIGNMENT_CENTER
	var total := UiFormat.money(offer.total_price())
	var unit := "%d × %s" % [offer.quantity, UiFormat.money(offer.unit_price)]
	if offer.is_export():
		var market := _session.data.markets[offer.market_id]
		total = "≈ " + UiFormat.money(_session.economy.export_unit_value(offer) * offer.quantity)
		unit = (
			"%d × %.2f %s · gümrük düşülmüş"
			% [offer.quantity, offer.foreign_unit_price, market.currency]
		)
	var total_label := UiKit.label(total, &"FigureLabel")
	total_label.add_theme_font_size_override("font_size", 28)
	total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stub.add_child(total_label)
	var unit_label := UiKit.label(unit, &"NoteLabel")
	unit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stub.add_child(unit_label)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	stub.add_child(gap)
	var buttons := UiKit.row(8)
	stub.add_child(buttons)
	var reject := UiKit.button("Reddet", "close", &"DangerButton", Vector2(122, 50))
	reject.name = "RejectButton"
	reject.pressed.connect(_on_reject_pressed.bind(offer.id))
	buttons.add_child(reject)
	var accept := UiKit.button("Kabul et", "check", &"ConfirmButton", Vector2(122, 50))
	accept.name = "AcceptButton"
	accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accept.pressed.connect(_on_accept_pressed.bind(offer.id))
	buttons.add_child(accept)
	return stub


func _on_accept_pressed(order_id: StringName) -> void:
	_session.economy.accept(order_id)


func _on_reject_pressed(order_id: StringName) -> void:
	_session.economy.reject(order_id)


func _on_phase_changed(phase: TimeSystem.Phase) -> void:
	if phase == TimeSystem.Phase.MORNING and not _session.economy.offers.is_empty():
		_auto_open()


func _auto_open() -> void:
	if popups == null:
		open()
	else:
		popups.request(self, _open_if_offers, PopupQueue.PRIORITY_OFFERS)


## Sırası geldiğinde teklifler hâlâ duruyorsa açılır.
func _open_if_offers() -> void:
	if not _session.economy.offers.is_empty():
		open()
