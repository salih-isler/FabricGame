extends GutTest
## Teklif reddetme ve işten çıkarmadan önce sorulan onay.

const MAIN_SCENE := preload("res://src/main/main.tscn")
const EARLY_CALENDAR := preload("res://tests/fixtures/early_calendar.gd")

var _main: Node
var _people: PeopleDialog
var _confirm: ConfirmDialog


func before_each() -> void:
	Game.autosave_enabled = false
	Game.new_game(5, EARLY_CALENDAR.load_data())
	_main = MAIN_SCENE.instantiate()
	add_child_autofree(_main)
	await wait_physics_frames(2)
	_people = _main.get_node("UI/PeopleDialog")
	_confirm = _people.get_node("ConfirmDialog")


func _press_fire(person: String) -> void:
	_people.open()
	var row: Node = _people.get_node("%StaffList").get_node(person)
	(row.find_child("FireButton", true, false) as Button).pressed.emit()


func test_rejecting_every_offer_closes_dialog() -> void:
	var offers: OffersDialog = _main.get_node("UI/OffersDialog")
	offers.open()
	var economy := Game.session.economy
	var left := economy.offers.size()
	assert_gt(left, 0)
	while left > 0:
		var card: Node = offers.get_node("%Cards").get_child(0)
		(card.find_child("RejectButton", true, false) as Button).pressed.emit()
		left -= 1
		assert_eq(economy.offers.size(), left)
	assert_true(economy.accepted.is_empty())
	assert_false(UiAnim.is_shown(offers))


func test_fire_waits_for_confirmation() -> void:
	_press_fire("Emre")
	assert_true(UiAnim.is_shown(_confirm))
	assert_true(Game.session.workers.workers.has(&"emre"), "Onaydan önce çıkarılmaz")
	(_confirm.get_node("%CancelButton") as Button).pressed.emit()
	assert_false(UiAnim.is_shown(_confirm))
	(_confirm.get_node("%ActionButton") as Button).pressed.emit()
	assert_true(Game.session.workers.workers.has(&"emre"), "Vazgeçilen iş sonradan yapılmaz")


func test_confirmed_fire_removes_only_that_worker() -> void:
	_press_fire("Emre")
	(_confirm.get_node("%ActionButton") as Button).pressed.emit()
	assert_false(Game.session.workers.workers.has(&"emre"))
	assert_eq(Game.session.workers.workers.size(), 3)
	assert_false(UiAnim.is_shown(_confirm))
