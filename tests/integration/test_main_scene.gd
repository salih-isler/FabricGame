extends GutTest
## Ana sahnenin bütünüyle açılıp birkaç oyun günü hatasız çalıştığını doğrular (duman testi).

const MAIN_SCENE := preload("res://src/main/main.tscn")
const EARLY_CALENDAR := preload("res://tests/fixtures/early_calendar.gd")

var _main: Node


func before_each() -> void:
	# Testler gerçek kayıt dosyasına dokunmaz.
	Game.autosave_enabled = false
	var data: GameData = EARLY_CALENDAR.load_data()
	data.config.story_enabled = false
	Game.new_game(5, data)
	_main = MAIN_SCENE.instantiate()
	add_child_autofree(_main)
	await wait_physics_frames(2)


func _session() -> GameSession:
	return Game.session


func test_scene_builds_everything() -> void:
	var workshop: Workshop = _main.get_node("Workshop")
	assert_eq(workshop.stations.size(), 4)
	assert_eq(workshop.workers.size(), 4)
	var offers: Control = _main.get_node("UI/OffersDialog")
	await wait_until(func() -> bool: return offers.visible, 2.0)
	assert_true(offers.visible, "Sabah teklifler açık")


func test_play_two_days_through_ui() -> void:
	var session := _session()
	var offers: OffersDialog = _main.get_node("UI/OffersDialog")
	for offer in session.economy.offers.duplicate():
		session.economy.accept(offer.id)
	assert_false(UiAnim.is_shown(offers), "Bütün teklifler kabul edilince pencere kapanır")

	session.workers.assign(&"emre", &"cutting")
	session.workers.assign(&"fatma", &"sanding")
	session.workers.assign(&"hasan_usta", &"assembly")
	session.workers.assign(&"murat", &"painting")
	var card: StoryCard = _main.get_node("UI/StoryCard")
	assert_false(UiAnim.is_shown(card), "Hikaye kapalı: kart gelmez")
	var hud: Hud = _main.get_node("UI/Hud")
	hud.get_node("%StartDayButton").pressed.emit()
	assert_eq(session.time.phase, TimeSystem.Phase.WORKDAY)
	var panel: ProductionPanel = _main.get_node("UI/ProductionPanel")
	panel.get_node("%ProductButtons/ChairButton").pressed.emit()
	panel.get_node("%ProductButtons/TableButton").pressed.emit()
	while session.time.phase == TimeSystem.Phase.WORKDAY:
		session.tick_minute()
	var day_end: DayEndScreen = _main.get_node("UI/DayEndScreen")
	# Gün sonu ve teklifler pencere sırasından bir sonraki karede açılır.
	await wait_until(func() -> bool: return day_end.visible, 5.0)
	assert_true(day_end.visible)
	day_end.get_node("%NextDayButton").pressed.emit()
	assert_eq(session.time.day, 2)
	await wait_until(func() -> bool: return offers.visible, 2.0)
	assert_true(offers.visible, "İkinci günün teklifleri açılır")


func test_game_over_screen_and_restart() -> void:
	var session := _session()
	session.data.config.debt_installments = {1: 100000000}
	session.time.start_workday()
	while session.time.phase == TimeSystem.Phase.WORKDAY:
		session.tick_minute()
	var game_over: GameOverScreen = _main.get_node("UI/GameOverScreen")
	assert_true(game_over.visible)
	assert_false(
		UiAnim.is_shown(_main.get_node("UI/DayEndScreen")), "İflasta gün sonu ekranı açılmaz"
	)
	# Ayarı geri al: varsayılan veri önbellekte paylaşılıyor.
	session.data.config.debt_installments = (
		GameData.load_from(GameData.DEFAULT_ROOT).config.debt_installments
	)


func _start_with_tutorial() -> TutorialOverlay:
	Game.settings.tutorial_done = false
	_main.queue_free()
	Game.new_game(5)
	_main = MAIN_SCENE.instantiate()
	add_child_autofree(_main)
	return _main.get_node("UI/TutorialOverlay")


func test_tutorial_runs_and_advances() -> void:
	var tutorial := _start_with_tutorial()
	assert_true(tutorial.is_running(), "İlk gün öğretici açılır")
	assert_eq(tutorial.step, 0, "İlk adım tezgaha dokunmak")
	(_main.get_node("Workshop") as Workshop).station_tapped.emit(&"cutting")
	await wait_until(func() -> bool: return tutorial.step >= 1, 2.0)
	assert_eq(tutorial.step, 1, "Tezgah seçilince sonraki adım")
	Game.settings.tutorial_done = true


## Hikaye açıkken sabah önce kart gelir; teklifler kart cevaplanıp kapanınca açılır.
func test_popups_open_one_after_another() -> void:
	_main.queue_free()
	var data: GameData = EARLY_CALENDAR.load_data()
	data.config.story_enabled = true
	Game.new_game(5, data)
	_main = MAIN_SCENE.instantiate()
	add_child_autofree(_main)
	await wait_physics_frames(3)
	var card: StoryCard = _main.get_node("UI/StoryCard")
	var offers: OffersDialog = _main.get_node("UI/OffersDialog")
	await wait_until(func() -> bool: return UiAnim.is_shown(card), 2.0)
	assert_true(UiAnim.is_shown(card), "Önce kart")
	assert_false(offers.visible, "Kart açıkken teklifler beklemede")
	card.get_node("%Choices/Choice0").pressed.emit()
	card.get_node("%ContinueButton").pressed.emit()
	await wait_until(func() -> bool: return UiAnim.is_shown(offers), 2.0)
	assert_true(UiAnim.is_shown(offers), "Kart kapanınca teklifler açılır")
	assert_false(UiAnim.is_shown(card))


func test_tutorial_skip_marks_done() -> void:
	var tutorial := _start_with_tutorial()
	tutorial.get_node("%SkipButton").pressed.emit()
	assert_false(tutorial.is_running())
	assert_true(Game.settings.tutorial_done)


func test_tutorial_hidden_when_done() -> void:
	Game.settings.tutorial_done = true
	assert_false(_main.get_node("UI/TutorialOverlay").is_running())


func test_settings_dialog_changes_volume() -> void:
	var dialog: SettingsDialog = _main.get_node("UI/SettingsDialog")
	_main.get_node("UI/Hud/%SettingsButton").pressed.emit()
	await wait_seconds(0.4)
	assert_true(UiAnim.is_shown(dialog))
	dialog.get_node("%MusicSlider").value = 20.0
	assert_almost_eq(Game.settings.music_volume, 0.2, 0.001)
	Game.settings.set_volumes(0.9, 0.6, 0.8)


func test_side_menu_drawers() -> void:
	var menu: SideMenu = _main.get_node("UI/SideMenu")
	var orders: Control = _main.get_node("UI/OrdersPanel")
	var production: Control = _main.get_node("UI/ProductionPanel")
	var roster: Control = _main.get_node("UI/RosterPanel")
	assert_false(
		orders.visible or production.visible or roster.visible, "Açılışta çekmeceler kapalı"
	)
	menu.tab_button("production").pressed.emit()
	assert_true(production.visible)
	assert_true(menu.tab_button("production").button_pressed)
	menu.tab_button("orders").pressed.emit()
	assert_true(orders.visible)
	assert_false(production.visible, "Aynı anda tek çekmece")
	menu.tab_button("orders").pressed.emit()
	assert_false(orders.visible, "Aynı sekmeye tekrar basınca kapanır")
	assert_eq(menu.current, "")
	_main.get_node("SelectionController").select(&"emre")
	assert_true(roster.visible, "İşçi seçilince Çalışanlar açılır")


func test_intro_letter_before_game() -> void:
	_main.queue_free()
	var data: GameData = EARLY_CALENDAR.load_data()
	data.config.story_enabled = false
	Game.new_game(5, data)
	Game.intro_pending = true
	_main = MAIN_SCENE.instantiate()
	add_child_autofree(_main)
	var intro: IntroScreen = _main.get_node("UI/IntroScreen")
	var offers: Control = _main.get_node("UI/OffersDialog")
	await wait_until(func() -> bool: return intro.visible, 2.0)
	assert_true(intro.is_playing(), "Yeni oyunda mektup açılır")
	assert_false(offers.visible, "Mektup varken teklifler beklemede")
	assert_eq(intro.page, 0)
	var next: Button = intro.get_node("%NextButton")
	await wait_until(func() -> bool: return not next.disabled, 3.0)
	intro.advance()
	assert_true(intro.get_node("%Body").visible_ratio >= 1.0, "İlk dokunuş yazıyı tamamlar")
	intro.advance()
	assert_eq(intro.page, 1, "İkinci dokunuş sayfayı çevirir")
	intro.get_node("%SkipButton").pressed.emit()
	await wait_until(func() -> bool: return offers.visible, 2.0)
	assert_false(intro.is_playing(), "Atla mektubu kapatır")
	assert_true(offers.visible, "Mektuptan sonra oyun başlar")
	assert_false(Game.intro_pending)


func test_bank_dialog_takes_loan() -> void:
	var dialog: BankDialog = _main.get_node("UI/BankDialog")
	_main.get_node("UI/Hud/%BankButton").pressed.emit()
	await wait_until(func() -> bool: return UiAnim.is_shown(dialog), 2.0)
	var before := _session().economy.money
	var amount: int = _session().data.config.bank_loan_options[0]
	dialog.get_node("%Options/Loan" + str(amount)).pressed.emit()
	assert_eq(_session().economy.money, before + amount)
	assert_gt(_session().bank.debt(), 0)
	assert_eq(dialog.get_node("%Loans").get_child_count(), 1, "Açık kredi listelenir")


func test_machine_drag_from_slot_to_floor() -> void:
	var session := _session()
	session.economy.money = 100000
	var slots: MachineSlots = _main.get_node("UI/MachineSlots")
	assert_false(slots.visible, "Depo boşken slot görünmez")
	assert_true(session.purchase_machine(&"assembly"))
	assert_true(slots.visible)
	assert_not_null(slots.slot_button(&"assembly"))
	var workshop: Workshop = _main.get_node("Workshop")
	var cell := session.facility.free_cells()[0]
	var world := workshop.to_global(workshop.grid.cell_to_world(cell))
	var screen := workshop.get_viewport().get_canvas_transform() * world
	assert_eq(workshop.screen_to_cell(screen), cell, "Ekran ↔ hücre dönüşümü")
	slots.drag_started.emit(&"assembly")
	slots.drag_moved.emit(&"assembly", screen)
	slots.drag_dropped.emit(&"assembly", screen)
	assert_eq(session.facility.count_of(&"assembly"), 2, "Bırakılan hücreye kuruldu")
	assert_false(slots.visible, "Depo boşalınca slot gizlenir")
