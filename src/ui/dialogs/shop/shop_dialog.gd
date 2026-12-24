class_name ShopDialog
extends Control
## Eklenti mağazası (görev 2.3): ad, açıklama, fiyat ve "Satın al".
## Henüz açılmamış eklentiler gün numarasıyla, alınmış olanlar "Sende" olarak görünür.

const CARD_FONT_SIZE := 17

var _session: GameSession

@onready var _cards: VBoxContainer = %Cards
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_close_button.pressed.connect(hide)


func bind(session: GameSession) -> void:
	_session = session
	session.upgrade_bought.connect(_refresh.unbind(1))
	session.economy.money_changed.connect(_refresh.unbind(1))
	session.time.phase_changed.connect(_refresh.unbind(1))
	_refresh()


func open() -> void:
	show()
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	for child in _cards.get_children():
		child.queue_free()
	for upgrade in _session.data.upgrade_list():
		_cards.add_child(_make_card(upgrade))


func _make_card(upgrade: UpgradeDef) -> Control:
	var panel := PanelContainer.new()
	panel.name = String(upgrade.id).to_pascal_case()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var text := Label.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", CARD_FONT_SIZE)
	text.text = (
		"%s · %s\n%s" % [upgrade.display_name, UiFormat.money(upgrade.price), upgrade.description]
	)
	row.add_child(text)
	var buy := Button.new()
	buy.name = "BuyButton"
	buy.custom_minimum_size = Vector2(140, 52)
	if upgrade.id in _session.owned_upgrades:
		buy.text = "Sende"
		buy.disabled = true
	elif _session.time.day < upgrade.unlock_day:
		buy.text = "%d. gün" % upgrade.unlock_day
		buy.disabled = true
	else:
		buy.text = "Satın al"
		buy.disabled = not _session.can_buy_upgrade(upgrade.id)
		buy.pressed.connect(_session.buy_upgrade.bind(upgrade.id))
	row.add_child(buy)
	return panel
