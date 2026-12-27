class_name ShopDialog
extends Control
## Mağaza kataloğu: resimli üç sekme.
##   Eklentiler (görev 2.3, 3.3, 3.4): not defteri, kart basma, depo, araçlar...
##   Makineler (görev 3.1, 3.2): satın alınıp atölyeye yerleştirilir; aynı türden ikincisi
##   ikinci hat olur.
##   Atölye (görev 3.5): bir sonraki büyüme aşamasına genişletme.

const BUTTON_SIZE := Vector2(128, 48)
const PICTURE_SIZE := Vector2(116, 96)
const PRODUCT_SIZE := Vector2(33, 32)
## Eklenti → resmi: atölyedeki eşya, yoksa ikon.
const UPGRADE_PROPS: Dictionary[StringName, String] = {
	&"pickup_truck": "truck",
	&"truck": "truck",
	&"warehouse": "prop_shelving",
	&"second_warehouse": "prop_lumber_rack",
	&"showroom": "prop_display_shelf",
}
const UPGRADE_ICONS: Dictionary[StringName, String] = {
	&"notebook": "notebook",
	&"time_clock": "clock",
}

var _session: GameSession

@onready var _upgrade_cards: GridContainer = %UpgradeCards
@onready var _machine_cards: GridContainer = %MachineCards
@onready var _stage_box: VBoxContainer = %StageBox
@onready var _close_button: Button = %CloseButton
@onready var _money: Label = %MoneyValue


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
	_money.text = UiFormat.money(_session.economy.money)
	UiKit.clear(_upgrade_cards)
	_upgrade_cards.add_child(_salesperson_card())
	for upgrade in _session.data.upgrade_list():
		_upgrade_cards.add_child(_upgrade_card(upgrade))
	UiKit.clear(_machine_cards)
	for type_id in IdSort.sorted(_session.data.stations.keys()):
		_machine_cards.add_child(_machine_card(_session.data.stations[type_id]))
	UiKit.clear(_stage_box)
	_stage_box.add_child(_stage_card())


## Katalog kutusu: solda resim, sağda ad ve açıklama, altta fiyat ve düğme.
## Dönen: [kutu, düğme].
func _card(id: String, picture: Control, title: String, body: Control, price: String) -> Array:
	var panel := UiKit.panel(&"Slip")
	panel.name = id.to_pascal_case()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := UiKit.row(12)
	panel.add_child(row)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var texts := UiKit.column(4)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	texts.add_child(UiKit.paragraph(title, &"HeadLabel"))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	texts.add_child(body)
	var footer := UiKit.row(8)
	texts.add_child(footer)
	var price_label := UiKit.label(price, &"FigureLabel")
	price_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(price_label)
	var button := UiKit.button("", "", &"ConfirmButton", BUTTON_SIZE)
	button.name = "BuyButton"
	footer.add_child(button)
	return [panel, button]


## Henüz açılmamış ya da zaten alınmış: düğme kilitli durur.
static func _lock(button: Button, text: String, icon_name := "lock") -> void:
	button.text = text
	button.icon = UiKit.icon_texture(icon_name)
	button.disabled = true


## Mağaza tezgahına sonradan alınan satış görevlisi.
func _salesperson_card() -> Control:
	var config := _session.data.config
	var bonus := (
		"Mağazanın önündeki tezgahta durur: %%%d daha çok müşteri."
		% roundi(config.retail_salesperson_bonus * 100.0)
	)
	var parts := _card(
		"salesperson",
		SpritePicture.of_prop("prop_counter", PICTURE_SIZE),
		"Satış görevlisi (%s)" % config.retail_salesperson_name,
		UiKit.paragraph(bonus, &"NoteLabel"),
		UiFormat.money(config.retail_salesperson_wage) + "/gün"
	)
	var button: Button = parts[1]
	if _session.retail.has_salesperson:
		_lock(button, "Çalışıyor", "check")
	elif _session.time.day < config.retail_salesperson_unlock_day:
		_lock(button, "%d. gün" % config.retail_salesperson_unlock_day)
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
		_upgrade_picture(upgrade.id),
		upgrade.display_name,
		UiKit.paragraph(upgrade.description, &"NoteLabel"),
		UiFormat.money(upgrade.price)
	)
	var button: Button = parts[1]
	if upgrade.id in _session.owned_upgrades:
		_lock(button, "Sende", "check")
	elif _session.facility.stage < upgrade.stage:
		_lock(button, "%d. aşama" % upgrade.stage)
	elif _session.time.day < upgrade.unlock_day:
		_lock(button, "%d. gün" % upgrade.unlock_day)
	else:
		button.text = "Satın al"
		button.disabled = not _session.can_buy_upgrade(upgrade.id)
		button.pressed.connect(_session.buy_upgrade.bind(upgrade.id))
	return parts[0]


static func _upgrade_picture(upgrade_id: StringName) -> Control:
	if UPGRADE_PROPS.has(upgrade_id):
		return SpritePicture.of_prop(UPGRADE_PROPS[upgrade_id], PICTURE_SIZE)
	var icon := UiKit.icon(UPGRADE_ICONS.get(upgrade_id, "box"), 60)
	icon.custom_minimum_size.x = PICTURE_SIZE.x
	return icon


func _machine_card(station: StationDef) -> Control:
	var body := UiKit.column(0)
	var owned := _session.facility.count_of(station.id)
	body.add_child(UiKit.label("Atölyede %d tane. Bunlar için gerekli:" % owned, &"NoteLabel"))
	var products := HFlowContainer.new()
	products.mouse_filter = Control.MOUSE_FILTER_IGNORE
	products.add_theme_constant_override("h_separation", 2)
	body.add_child(products)
	for product_id in IdSort.sorted(_session.data.products.keys()):
		var steps := _session.data.products[product_id].steps
		if steps.any(func(step: ProductStep) -> bool: return step.station_id == station.id):
			products.add_child(SpritePicture.of_product(product_id, PRODUCT_SIZE))
	var parts := _card(
		String(station.id),
		SpritePicture.of_machine(station.visual, PICTURE_SIZE),
		station.display_name,
		body,
		UiFormat.money(station.price)
	)
	var button: Button = parts[1]
	if not _session.facility.is_unlocked(station.id):
		_lock(button, "%d. aşama" % station.stage)
	else:
		button.text = "Satın al"
		button.disabled = _session.economy.money < station.price or _session.is_over
		button.pressed.connect(_on_machine_pressed.bind(station.id))
	return parts[0]


## Büyüme: aşamaların sırası, solda kroki, sağda sonraki aşamanın getirdikleri.
func _stage_card() -> Control:
	var page := UiKit.column(18)
	page.add_child(_stage_steps())
	var current := _session.facility.current_stage()
	var target := _session.facility.next_stage()
	var shown := target if target != null else current
	var row := UiKit.row(28)
	page.add_child(row)
	var plan := FloorPlan.new()
	plan.show_sizes(current.size if current != null else shown.size, shown.size)
	row.add_child(plan)
	var texts := UiKit.column(10)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	if target == null:
		texts.add_child(UiKit.label(current.display_name, &"TitleLabel"))
		texts.add_child(_stage_line("star", "En büyük aşamadasın.", UiPalette.INK))
		return page
	texts.add_child(UiKit.label(target.display_name, &"TitleLabel"))
	var area := "Atölye %d×%d olur" % [target.size.x, target.size.y]
	texts.add_child(_stage_line("plan", area, UiPalette.INK))
	texts.add_child(_stage_line("warning", "Yeni dert: %s" % target.description, UiPalette.BAD))
	var price := UiKit.label(UiFormat.money(target.price), &"FigureLabel")
	price.add_theme_font_size_override("font_size", 34)
	texts.add_child(price)
	var button := UiKit.wide_button("Genişlet", "expand", &"ConfirmButton", Vector2(240, 58))
	button.name = "BuyButton"
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.disabled = not _session.can_advance_stage()
	button.pressed.connect(_session.advance_stage)
	texts.add_child(button)
	return page


static func _stage_line(icon_name: String, text: String, color: Color) -> Control:
	var line := UiKit.row(10)
	line.add_child(UiKit.icon(icon_name, 24, color))
	line.add_child(UiKit.paragraph(text))
	return line


func _stage_steps() -> Control:
	var row := UiKit.row(4)
	for item in _session.data.config.stages:
		var reached := item.stage <= _session.facility.stage
		var step := UiKit.panel(&"Bar" if item.stage == _session.facility.stage else &"Inset")
		step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var color := UiPalette.INK if reached else UiPalette.MUTED
		if item.stage == _session.facility.stage:
			color = Color.WHITE
		var text := UiKit.label("%d. %s" % [item.stage, item.display_name], &"StrongLabel", color)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		step.add_child(text)
		row.add_child(step)
	return row


## Makine depoya girer; sağdaki slottan sürüklenerek yerleştirilir.
func _on_machine_pressed(type_id: StringName) -> void:
	if _session.purchase_machine(type_id):
		var name := _session.data.stations[type_id].display_name
		Game.notify("%s depoda: sağdaki slottan sürükleyip yerleştir" % name)
		UiAnim.close(self)
