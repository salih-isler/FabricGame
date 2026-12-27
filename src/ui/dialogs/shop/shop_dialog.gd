class_name ShopDialog
extends Control
## Mağaza: üç sekme.
##   Eklentiler (görev 2.3, 3.3, 3.4): not defteri, kart basma, depo, araçlar...
##   Makineler (görev 3.1, 3.2): satın alınıp atölyeye yerleştirilir; aynı türden ikincisi
##   ikinci hat olur.
##   Atölye (görev 3.5): bir sonraki büyüme aşamasına genişletme.

const CARD_FONT_SIZE := 17
const BUTTON_SIZE := Vector2(150, 52)

var _session: GameSession

@onready var _upgrade_cards: VBoxContainer = %UpgradeCards
@onready var _machine_cards: VBoxContainer = %MachineCards
@onready var _stage_box: VBoxContainer = %StageBox
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_close_button.pressed.connect(func() -> void: UiAnim.close(self))


func bind(session: GameSession) -> void:
	_session = session
	session.upgrade_bought.connect(_refresh.unbind(1))
	session.machine_bought.connect(_refresh.unbind(1))
	session.stage_advanced.connect(_refresh.unbind(1))
	session.economy.money_changed.connect(_refresh.unbind(1))
	session.time.phase_changed.connect(_refresh.unbind(1))
	_refresh()


func open() -> void:
	UiAnim.open(self)
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	_clear(_upgrade_cards)
	_upgrade_cards.add_child(_salesperson_card())
	for upgrade in _session.data.upgrade_list():
		_upgrade_cards.add_child(_upgrade_card(upgrade))
	_clear(_machine_cards)
	for type_id in IdSort.sorted(_session.data.stations.keys()):
		_machine_cards.add_child(_machine_card(_session.data.stations[type_id]))
	_clear(_stage_box)
	_stage_box.add_child(_stage_card())


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _card(id: String, text: String) -> Array:
	var panel := PanelContainer.new()
	panel.name = id.to_pascal_case()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", CARD_FONT_SIZE)
	label.text = text
	row.add_child(label)
	var button := Button.new()
	button.name = "BuyButton"
	button.theme_type_variation = &"ConfirmButton"
	button.custom_minimum_size = BUTTON_SIZE
	row.add_child(button)
	return [panel, button]


## Mağaza tezgahına sonradan alınan satış görevlisi.
func _salesperson_card() -> Control:
	var config := _session.data.config
	var parts := _card(
		"salesperson",
		(
			"Satış görevlisi (%s) · %s/gün\nMağazanın önündeki tezgahta durur: %%%d daha çok müşteri."
			% [
				config.retail_salesperson_name,
				UiFormat.money(config.retail_salesperson_wage),
				roundi(config.retail_salesperson_bonus * 100.0),
			]
		)
	)
	var button: Button = parts[1]
	if _session.retail.has_salesperson:
		button.text = "Çalışıyor"
		button.disabled = true
	elif _session.time.day < config.retail_salesperson_unlock_day:
		button.text = "%d. gün" % config.retail_salesperson_unlock_day
		button.disabled = true
	else:
		button.text = "İşe al"
		button.disabled = not _session.can_hire_salesperson()
		button.pressed.connect(_on_hire_salesperson)
	return parts[0]


func _on_hire_salesperson() -> void:
	if _session.hire_salesperson():
		_refresh()


func _upgrade_card(upgrade: UpgradeDef) -> Control:
	var parts := _card(
		String(upgrade.id),
		"%s · %s\n%s" % [upgrade.display_name, UiFormat.money(upgrade.price), upgrade.description]
	)
	var button: Button = parts[1]
	if upgrade.id in _session.owned_upgrades:
		button.text = "Sende"
		button.disabled = true
	elif _session.facility.stage < upgrade.stage:
		button.text = "%d. aşama" % upgrade.stage
		button.disabled = true
	elif _session.time.day < upgrade.unlock_day:
		button.text = "%d. gün" % upgrade.unlock_day
		button.disabled = true
	else:
		button.text = "Satın al"
		button.disabled = not _session.can_buy_upgrade(upgrade.id)
		button.pressed.connect(_session.buy_upgrade.bind(upgrade.id))
	return parts[0]


func _machine_card(station: StationDef) -> Control:
	var owned := _session.facility.count_of(station.id)
	var products: PackedStringArray = []
	for product_id in IdSort.sorted(_session.data.products.keys()):
		for step in _session.data.products[product_id].steps:
			if step.station_id == station.id:
				products.append(_session.data.products[product_id].display_name)
				break
	var parts := _card(
		String(station.id),
		(
			"%s · %s · atölyede %d\nKullanan ürünler: %s"
			% [station.display_name, UiFormat.money(station.price), owned, ", ".join(products)]
		)
	)
	var button: Button = parts[1]
	if not _session.facility.is_unlocked(station.id):
		button.text = "%d. aşama" % station.stage
		button.disabled = true
	else:
		button.text = "Satın al"
		button.disabled = _session.economy.money < station.price or _session.is_over
		button.pressed.connect(_on_machine_pressed.bind(station.id))
	return parts[0]


func _stage_card() -> Control:
	var current := _session.facility.current_stage()
	var target := _session.facility.next_stage()
	var current_name := current.display_name if current != null else "Atölye"
	if target == null:
		var done := Label.new()
		done.text = "%s: en büyük aşamadasın." % current_name
		done.add_theme_font_size_override("font_size", CARD_FONT_SIZE)
		return done
	var parts := _card(
		"stage",
		(
			"Şu an: %s\nSonraki: %s · %s\nAtölye %d×%d olur. Yeni dert: %s"
			% [
				current_name,
				target.display_name,
				UiFormat.money(target.price),
				target.size.x,
				target.size.y,
				target.description,
			]
		)
	)
	var button: Button = parts[1]
	button.text = "Genişlet"
	button.disabled = not _session.can_advance_stage()
	button.pressed.connect(_session.advance_stage)
	return parts[0]


## Makine depoya girer; sağdaki slottan sürüklenerek yerleştirilir.
func _on_machine_pressed(type_id: StringName) -> void:
	if _session.purchase_machine(type_id):
		var name := _session.data.stations[type_id].display_name
		Game.notify("%s depoda: sağdaki slottan sürükleyip yerleştir" % name)
		UiAnim.close(self)
