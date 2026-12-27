class_name OrdersPanel
extends MarginContainer
## Sol üstte kabul edilmiş siparişler: müşteri, ürün, stok/istenen ve son gün.
## "Teklifler" düğmesi günün tekliflerini açar.

signal offers_requested

const LINE_FONT_SIZE := 16
const LATE_COLOR := Color(1.0, 0.55, 0.45)
const READY_COLOR := Color(0.55, 0.9, 0.55)

var _session: GameSession

@onready var _lines: VBoxContainer = %Lines
@onready var _offers_button: Button = %OffersButton
@onready var _empty_label: Label = %EmptyLabel
@onready var _effects_label: Label = %EffectsLabel


func _ready() -> void:
	_offers_button.pressed.connect(offers_requested.emit)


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
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	var economy := _session.economy
	var stock_left: Dictionary[StringName, int] = {}
	for product_id in _session.data.products:
		stock_left[product_id] = _session.production.finished_count(product_id)
	for order in economy.accepted:
		var definition := order.definition
		var product := _session.data.products[definition.product_id]
		var ready := mini(stock_left[product.id], order.remaining())
		stock_left[product.id] -= ready
		var label := Label.new()
		label.add_theme_font_size_override("font_size", LINE_FONT_SIZE)
		label.text = (
			"%s\n  %s: %d/%d hazır · son gün %d"
			% [
				definition.customer,
				product.display_name,
				ready,
				order.remaining(),
				definition.due_day
			]
		)
		if ready >= order.remaining():
			label.add_theme_color_override("font_color", READY_COLOR)
		elif definition.due_day <= _session.time.day:
			label.add_theme_color_override("font_color", LATE_COLOR)
		_lines.add_child(label)
	_empty_label.visible = economy.accepted.is_empty()
	var first_day := _session.data.first_order_day()
	_empty_label.text = (
		"Siparişler %d. günde başlar." % first_day
		if _session.time.day < first_day
		else "Kabul edilmiş sipariş yok."
	)
	_offers_button.text = "Teklifler (%d) · İtibar %d" % [economy.offers.size(), economy.reputation]
	_offers_button.disabled = economy.offers.is_empty()
	var effect_lines: PackedStringArray = []
	for effect in _session.effects.effects:
		effect_lines.append("%s (%d gün)" % [effect.title, effect.days_left])
	_effects_label.visible = not effect_lines.is_empty()
	_effects_label.text = "Etkiler: " + ", ".join(effect_lines)
