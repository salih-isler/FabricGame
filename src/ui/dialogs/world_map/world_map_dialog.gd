class_name WorldMapDialog
extends Control
## Dünya haritası ve pazarlar (görev 4.4, 4.5): her pazarın istekleri, kuru, gümrüğü, nakliye
## süresi, tahsilat riski; fuara katılarak pazar açma; yoldaki ihracat ödemeleri.

const FONT_SIZE := 15

var _session: GameSession

@onready var _map: WorldMapView = %Map
@onready var _markets: VBoxContainer = %Markets
@onready var _summary: Label = %Summary
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_close_button.pressed.connect(func() -> void: UiAnim.close(self))


func bind(session: GameSession) -> void:
	_session = session
	_map.bind(session)
	session.economy.markets_changed.connect(_refresh)
	session.economy.money_changed.connect(_refresh.unbind(1))
	session.stage_advanced.connect(_refresh.unbind(1))


func open() -> void:
	UiAnim.open(self)
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	_map.queue_redraw()
	for child in _markets.get_children():
		_markets.remove_child(child)
		child.queue_free()
	var economy := _session.economy
	for market in _session.data.market_list():
		var panel := PanelContainer.new()
		panel.name = String(market.id).to_pascal_case()
		var row := HBoxContainer.new()
		panel.add_child(row)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.text = (
			"%s · 1 %s = ₺%.2f\n%s\nGümrük %%%d · nakliye %d gün · gecikme riski %%%d"
			% [
				market.display_name,
				market.currency,
				economy.rates[market.id],
				market.wants,
				roundi(market.customs * 100.0),
				market.shipping_days,
				roundi(market.payment_risk * 100.0),
			]
		)
		row.add_child(label)
		var button := Button.new()
		button.name = "OpenButton"
		button.theme_type_variation = &"ConfirmButton"
		button.custom_minimum_size = Vector2(150, 50)
		if economy.is_market_open(market.id):
			button.text = "Açık"
			button.disabled = true
		elif _session.facility.stage < market.unlock_stage:
			button.text = "%d. aşama" % market.unlock_stage
			button.disabled = true
		else:
			button.text = "Fuara katıl\n%s" % UiFormat.money(market.entry_cost)
			button.disabled = not _session.can_open_market(market.id)
			button.pressed.connect(_session.open_market.bind(market.id))
		row.add_child(button)
		_markets.add_child(panel)
	var pending := 0.0
	for receivable in economy.receivables:
		pending += receivable.foreign_amount * economy.rates[receivable.market_id]
	_summary.text = (
		"İtibar: %d · Yoldaki ihracat ödemeleri: ≈ %s (%d sevkiyat)"
		% [economy.reputation, UiFormat.money(roundi(pending)), economy.receivables.size()]
	)
