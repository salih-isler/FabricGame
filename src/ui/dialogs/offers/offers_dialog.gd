class_name OffersDialog
extends Control
## Günün sipariş teklifleri: her teklif için müşteri, açıklama, tutar, son gün, "Reddet" ve
## "Kabul et".
## Sabah teklif varsa kendiliğinden açılır.

const CARD_FONT_SIZE := 17

## Verilirse sabah kendiliğinden açılış pencere sırasına girer.
var popups: PopupQueue
var _session: GameSession

@onready var _cards: VBoxContainer = %Cards
@onready var _close_button: Button = %CloseButton
@onready var _empty_label: Label = %EmptyLabel


func _ready() -> void:
	_close_button.pressed.connect(func() -> void: UiAnim.close(self))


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
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	for offer in _session.economy.offers:
		_cards.add_child(_make_card(offer))
	_empty_label.visible = _session.economy.offers.is_empty()
	if visible and _session.economy.offers.is_empty():
		UiAnim.close(self)


func _make_card(offer: OrderDef) -> Control:
	var product := _session.data.products[offer.product_id]
	var panel := PanelContainer.new()
	panel.name = String(offer.id).to_pascal_case()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var text := Label.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", CARD_FONT_SIZE)
	text.text = (
		"%s\n%s\n%d %s × %s = %s · son gün: %d. gün"
		% [
			offer.customer,
			offer.description,
			offer.quantity,
			product.display_name,
			UiFormat.money(offer.unit_price),
			UiFormat.money(offer.total_price()),
			offer.due_day,
		]
	)
	if offer.is_export():
		var market := _session.data.markets[offer.market_id]
		text.text = (
			"%s · %s\n%s\n%d %s × %.2f %s (bugün ≈ %s, gümrük düşülmüş) · son gün: %d. gün · nakliye %d gün"
			% [
				offer.customer,
				market.display_name,
				offer.description,
				offer.quantity,
				product.display_name,
				offer.foreign_unit_price,
				market.currency,
				UiFormat.money(_session.economy.export_unit_value(offer) * offer.quantity),
				offer.due_day,
				market.shipping_days,
			]
		)
	row.add_child(text)
	var reject := Button.new()
	reject.name = "RejectButton"
	reject.theme_type_variation = &"DangerButton"
	reject.text = "Reddet"
	reject.custom_minimum_size = Vector2(110, 52)
	reject.pressed.connect(_on_reject_pressed.bind(offer.id))
	row.add_child(reject)
	var accept := Button.new()
	accept.name = "AcceptButton"
	accept.theme_type_variation = &"ConfirmButton"
	accept.text = "Kabul et"
	accept.custom_minimum_size = Vector2(130, 52)
	accept.pressed.connect(_on_accept_pressed.bind(offer.id))
	row.add_child(accept)
	return panel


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
