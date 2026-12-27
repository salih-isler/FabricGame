extends GutTest
## Yeni arayüz: bütün pencereler ekrana sığar, ikon dosyaları yerindedir ve metre günü gösterir.

const MAIN := preload("res://src/main/main.tscn")
const DIALOGS: Array[String] = [
	"ShopDialog",
	"PeopleDialog",
	"BankDialog",
	"SettingsDialog",
	"WorldMapDialog",
	"OffersDialog",
]
const DRAWERS: Dictionary[String, String] = {
	"orders": "OrdersPanel",
	"production": "ProductionPanel",
	"roster": "RosterPanel",
}

var _main: Node


func before_each() -> void:
	Game.autosave_enabled = false
	Game.settings.tutorial_done = true
	Game.new_game(5)
	Game.intro_pending = false
	_main = MAIN.instantiate()
	add_child_autofree(_main)
	await wait_physics_frames(2)


func after_each() -> void:
	Game.session = null


func test_dialogs_fit_on_screen_when_factory_is_big() -> void:
	_grow()
	for dialog_name in DIALOGS:
		var dialog: Control = _main.get_node("UI/" + dialog_name)
		dialog.call("open")
		await wait_seconds(0.4)
		var panel := dialog.get_node_or_null("Center/Panel") as Control
		_assert_inside(panel if panel != null else dialog, dialog_name)
		dialog.hide()


func test_drawers_fit_on_screen_when_factory_is_big() -> void:
	_grow()
	var menu: SideMenu = _main.get_node("UI/SideMenu")
	for key in DRAWERS:
		menu.open(key)
		await wait_seconds(0.3)
		_assert_inside(_main.get_node("UI/%s/Panel" % DRAWERS[key]), key)
		menu.close()


func test_long_receipt_fits_on_screen() -> void:
	var report := DayReport.new()
	report.day = 40
	for i in 20:
		report.failed_orders.append(Game.session.data.orders.values()[0])
	var screen: DayEndScreen = _main.get_node("UI/DayEndScreen")
	screen.show_report(report)
	await wait_seconds(0.4)
	_assert_inside(screen.get_node("Center/Panel"), "Gün sonu fişi")


func test_offer_badge_counts_offers() -> void:
	var economy := Game.session.economy
	economy.offers.assign(Game.session.data.orders.values().slice(0, 2))
	economy.offers_changed.emit()
	var tab: Button = _main.get_node("UI/SideMenu").tab_button("orders")
	var badge: Label = tab.get_node("Badge")
	assert_eq(badge.text, "2")
	assert_true(badge.visible)
	economy.offers.clear()
	economy.offers_changed.emit()
	assert_false(badge.visible)


func test_tape_follows_the_day() -> void:
	var tape: DayTape = _main.get_node("UI/Hud/%Tape")
	var time := Game.session.time
	assert_eq(tape.ratio(), 0.0)
	time.minute_of_day = (time.work_start + time.work_end) / 2
	assert_almost_eq(tape.ratio(), 0.5, 0.01)
	time.minute_of_day = time.work_end + 60
	assert_eq(tape.ratio(), 1.0, "Mesaide metre sonda kalır")


func test_every_stat_and_tab_has_an_icon() -> void:
	var names: Array[String] = []
	for stat in WorkerDef.STAT_KEYS:
		names.append(String(stat))
	names.append_array(SideMenu.ICONS.values())
	for icon_name in names:
		assert_true(ResourceLoader.exists(UiKit.ICON_FOLDER + icon_name + ".svg"), icon_name)


## Son aşama, her makineden biri: en çok ürün ve en uzun listeler.
func _grow() -> void:
	var session := Game.session
	session.economy.money = 100000000
	while session.facility.next_stage() != null:
		if not session.advance_stage():
			break
	assert_null(session.facility.next_stage(), "Son aşamaya ulaşılmalı")
	for type_id: StringName in session.data.stations:
		for cell in session.facility.free_cells():
			if session.machine_problem(type_id, cell) == "":
				session.buy_machine(type_id, cell)
				break
	session.economy.offers.assign(session.data.orders.values())
	session.economy.offers_changed.emit()


func _assert_inside(control: Control, what: String) -> void:
	var screen := control.get_viewport_rect().grow(1.0)
	assert_true(control.is_visible_in_tree(), what)
	assert_true(
		screen.encloses(control.get_global_rect()), "%s: %s" % [what, control.get_global_rect()]
	)
