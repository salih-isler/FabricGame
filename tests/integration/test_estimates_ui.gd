extends GutTest
## Oyuncu arayüzde gerçek değerleri asla görmez; yalnız tahmin aralığı ya da "?" görür.

const ROSTER_SCENE := preload("res://src/ui/hud/roster_panel.tscn")
const SHOP_SCENE := preload("res://src/ui/dialogs/shop/shop_dialog.tscn")

var _session: GameSession
var _roster: RosterPanel


func before_each() -> void:
	_session = GameSession.new(8, GameData.load_from(GameData.DEFAULT_ROOT))
	_roster = ROSTER_SCENE.instantiate()
	add_child_autofree(_roster)
	_roster.bind(_session)


func test_details_hidden_until_selection() -> void:
	assert_false(_roster.get_node("%Details").visible)
	_roster.set_selected(&"hasan_usta")
	assert_true(_roster.get_node("%Details").visible)


func test_shown_values_are_estimates_not_truth() -> void:
	# "Oyuncu gerçek sayıyı göremiyor" şartı.
	for worker in _session.workers.worker_list():
		_roster.set_selected(worker.id())
		for stat in WorkerDef.STAT_KEYS:
			var shown := _roster.shown_text(stat)
			assert_eq(shown, _session.knowledge.text(worker.id(), stat))
			assert_true(
				shown == "?" or shown.contains("–"), "%s %s: %s" % [worker.id(), stat, shown]
			)


func test_hidden_stats_show_question_mark() -> void:
	_roster.set_selected(&"emre")
	assert_eq(_roster.shown_text(&"attention"), "?")
	assert_eq(_roster.shown_text(&"teamwork"), "?")


func test_details_update_after_upgrade() -> void:
	_roster.set_selected(&"murat")
	assert_eq(_roster.shown_text(&"stamina"), "?")
	_session.time.day = 10
	_session.economy.money = 100000
	_session.buy_upgrade(&"time_clock")
	assert_ne(_roster.shown_text(&"stamina"), "?")


func test_shop_buttons_reflect_state() -> void:
	var shop: ShopDialog = SHOP_SCENE.instantiate()
	add_child_autofree(shop)
	shop.bind(_session)
	shop.open()
	await wait_physics_frames(1)
	var button: Button = shop.get_node("%UpgradeCards/Notebook").find_child(
		"BuyButton", true, false
	)
	assert_true(button.disabled, "1. gün kilitli")
	assert_eq(button.text, "4. gün")
