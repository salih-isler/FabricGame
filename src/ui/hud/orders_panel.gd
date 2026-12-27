class_name OrdersPanel
extends MarginContainer
## Kabul edilmiş siparişler: ürün resmi, müşteri, hazır/istenen ve son gün.
## "Teklifler" düğmesi günün tekliflerini açar.

signal offers_requested

const MAX_LIST_HEIGHT := 330.0

var _session: GameSession

@onready var _lines: VBoxContainer = %Lines
@onready var _offers_button: Button = %OffersButton
@onready var _empty_label: Label = %EmptyLabel
@onready var _effects_label: Label = %EffectsLabel
@onready var _reputation: Label = %ReputationValue


func _ready() -> void:
	_offers_button.pressed.connect(offers_requested.emit)
	UiKit.fit_scroll(%Scroll, _lines, MAX_LIST_HEIGHT)


func bind(session: GameSession) -> void:
	_session = session
	session.economy.orders_changed.connect(_refresh)
	session.economy.offers_changed.connect(_refresh)
	session.production.job_finished.connect(_refresh.unbind(2))
	session.production.stock_changed.connect(_refresh)
	session.time.phase_changed.connect(_refresh.unbind(1))
	session.effects.effects_changed.connect(_refresh)
	session.economy.reputation_changed.connect(_refresh.unbind(1))
	_refresh()


func _refresh() -> void:
	UiKit.clear(_lines)
	var economy := _session.economy
	var stock_left: Dictionary[StringName, int] = {}
	for product_id in _session.data.products:
		stock_left[product_id] = _session.production.finished_count(product_id)
	for order in economy.accepted:
		var product_id := order.definition.product_id
		var ready := mini(stock_left[product_id], order.remaining())
		stock_left[product_id] -= ready
		_lines.add_child(_make_line(order, ready))
	_empty_label.visible = economy.accepted.is_empty()
	var first_day := _session.data.first_order_day()
	_empty_label.text = (
		"Siparişler %d. günde başlar." % first_day
		if _session.time.day < first_day
		else "Kabul edilmiş sipariş yok."
	)
	_offers_button.text = "Teklifler (%d)" % economy.offers.size()
	_offers_button.disabled = economy.offers.is_empty()
	_reputation.text = str(economy.reputation)
	var effect_lines: PackedStringArray = []
	for effect in _session.effects.effects:
		effect_lines.append("%s (%d gün)" % [effect.title, effect.days_left])
	_effects_label.visible = not effect_lines.is_empty()
	_effects_label.text = "Etkiler: " + ", ".join(effect_lines)


func _make_line(order: OrderState, ready: int) -> Control:
	var definition := order.definition
	var product := _session.data.products[definition.product_id]
	var is_ready := ready >= order.remaining()
	var is_late := not is_ready and definition.due_day <= _session.time.day
	var panel := UiKit.panel(&"Slip")
	var line := UiKit.row(10)
	panel.add_child(line)
	line.add_child(SpritePicture.of_product(product.id, Vector2(52, 58)))
	var texts := UiKit.column(3)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(texts)
	texts.add_child(UiKit.paragraph(definition.customer, &"StrongLabel"))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 8)
	bar.show_percentage = false
	bar.max_value = maxi(1, order.remaining())
	bar.value = ready
	texts.add_child(bar)
	var facts := UiKit.row(12)
	texts.add_child(facts)
	var count := "%d/%d %s" % [ready, order.remaining(), product.display_name]
	var count_color := UiPalette.GOOD if is_ready else UiPalette.INK
	facts.add_child(UiKit.fact("check" if is_ready else "box", count, count_color))
	var due_color := UiPalette.BAD if is_late else UiPalette.MUTED
	facts.add_child(UiKit.fact("calendar", "%d. gün" % definition.due_day, due_color))
	return panel
