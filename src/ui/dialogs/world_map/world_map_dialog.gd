class_name WorldMapDialog
extends Control
## Tam ekran dünya haritası ve pazarlar (görev 4.4, 4.5): haritadan ya da üstteki düğmelerden bir
## pazar seçilir; kartında istekleri, kuru, gümrüğü, nakliyesi, gecikme riski ve "Fuara katıl"
## durur. Üstte itibar ve yoldaki ihracat ödemeleri.

const TAB_SIZE := Vector2(0, 46)
const TAB_FONT_SIZE := 17

var _session: GameSession
var _selected: StringName = &""

@onready var _map: WorldMapView = %Map
@onready var _tabs: HBoxContainer = %Tabs
@onready var _summary: Label = %Summary
@onready var _name: Label = %MarketName
@onready var _info: Label = %MarketInfo
@onready var _open_button: Button = %OpenButton
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_close_button.pressed.connect(func() -> void: UiAnim.close(self))
	_open_button.pressed.connect(_on_open_pressed)
	_map.market_tapped.connect(select)


func bind(session: GameSession) -> void:
	_session = session
	_map.bind(session)
	_build_tabs()
	select(_easiest_market())
	# Harita yalnız rengi değişebilecekken yeniden çizilir; para değişince kart yeter.
	session.economy.markets_changed.connect(_map.queue_redraw)
	session.stage_advanced.connect(_map.queue_redraw.unbind(1))
	session.economy.markets_changed.connect(_refresh)
	session.economy.money_changed.connect(_refresh.unbind(1))
	session.stage_advanced.connect(_refresh.unbind(1))


func open() -> void:
	UiAnim.open(self)
	_map.queue_redraw()
	_refresh()


func select(market_id: StringName) -> void:
	_selected = market_id
	_map.selected = market_id
	_refresh()


func tab(market_id: StringName) -> Button:
	return _tabs.get_node(String(market_id).to_pascal_case())


## İlk açılabilecek pazar: en erken aşamadaki.
func _easiest_market() -> StringName:
	var best: MarketDef = null
	for market in _session.data.market_list():
		if best == null or market.unlock_stage < best.unlock_stage:
			best = market
	return best.id if best != null else &""


func _build_tabs() -> void:
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	for market in _session.data.market_list():
		var button := Button.new()
		button.name = String(market.id).to_pascal_case()
		button.text = market.display_name
		button.toggle_mode = true
		button.custom_minimum_size = TAB_SIZE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", TAB_FONT_SIZE)
		button.pressed.connect(select.bind(market.id))
		_tabs.add_child(button)


func _refresh() -> void:
	if not visible or _selected == &"":
		return
	for market in _session.data.market_list():
		tab(market.id).set_pressed_no_signal(market.id == _selected)
	_refresh_card(_session.data.markets[_selected])
	var economy := _session.economy
	var pending := 0.0
	for receivable in economy.receivables:
		pending += receivable.foreign_amount * economy.rates[receivable.market_id]
	_summary.text = (
		"İtibar: %d · Yoldaki ihracat ödemeleri: ≈ %s (%d sevkiyat)"
		% [economy.reputation, UiFormat.money(roundi(pending)), economy.receivables.size()]
	)


func _refresh_card(market: MarketDef) -> void:
	_name.text = market.display_name
	_info.text = (
		"%s\n1 %s = ₺%.2f\nGümrük %%%d · nakliye %d gün\nGecikme riski %%%d"
		% [
			market.wants,
			market.currency,
			_session.economy.rates[market.id],
			roundi(market.customs * 100.0),
			market.shipping_days,
			roundi(market.payment_risk * 100.0),
		]
	)
	if _session.economy.is_market_open(market.id):
		_open_button.text = "Pazar açık"
		_open_button.disabled = true
	elif _session.facility.stage < market.unlock_stage:
		_open_button.text = "%d. aşamada açılır" % market.unlock_stage
		_open_button.disabled = true
	else:
		_open_button.text = "Fuara katıl · %s" % UiFormat.money(market.entry_cost)
		_open_button.disabled = not _session.can_open_market(market.id)


func _on_open_pressed() -> void:
	_session.open_market(_selected)
