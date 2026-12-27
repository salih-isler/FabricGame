extends Node2D
## Giriş sahnesi: oyun oturumunu başlatır (kayıt varsa önce menü), dünyayı, kamerayı ve
## arayüzü birbirine bağlar.

## Gün sonu raporu, kamyonun yüklenip gidişi görünsün diye bu kadar saniye sonra açılır.
const DAY_END_DELAY := 2.2
## Tezgah penceresinin çekmece adı; menüde düğmesi yoktur, tezgaha dokununca açılır.
const STATION_DRAWER := "station"
## Üst çubuk ve altındaki metrenin yüksekliği.
const HUD_HEIGHT := 88.0

@onready var _workshop: Workshop = $Workshop
@onready var _camera: WorkshopCamera = $WorkshopCamera
@onready var _hud: Hud = $UI/Hud
@onready var _orders_panel: OrdersPanel = $UI/OrdersPanel
@onready var _production_panel: ProductionPanel = $UI/ProductionPanel
@onready var _roster_panel: RosterPanel = $UI/RosterPanel
@onready var _station_panel: StationPanel = $UI/StationPanel
@onready var _worker_picker: WorkerPickerDialog = $UI/WorkerPickerDialog
@onready var _side_menu: SideMenu = $UI/SideMenu
@onready var _intro: IntroScreen = $UI/IntroScreen
@onready var _bank_dialog: BankDialog = $UI/BankDialog
@onready var _machine_slots: MachineSlots = $UI/MachineSlots
@onready var _offers_dialog: OffersDialog = $UI/OffersDialog
@onready var _shop_dialog: ShopDialog = $UI/ShopDialog
@onready var _people_dialog: PeopleDialog = $UI/PeopleDialog
@onready var _world_dialog: WorldMapDialog = $UI/WorldMapDialog
@onready var _settings_dialog: SettingsDialog = $UI/SettingsDialog
@onready var _tutorial: TutorialOverlay = $UI/TutorialOverlay
@onready var _day_end_screen: DayEndScreen = $UI/DayEndScreen
@onready var _story_card: StoryCard = $UI/StoryCard
@onready var _popups: PopupQueue = $PopupQueue
@onready var _game_over_screen: GameOverScreen = $UI/GameOverScreen
@onready var _main_menu: MainMenu = $UI/MainMenu
@onready var _placement_banner: PanelContainer = $UI/PlacementBanner
@onready var _toast: Toast = $UI/Toast
@onready var _day_light: DayLight = $DayLight
@onready var _day_transition: DayTransition = $UI/DayTransition
@onready var _selection: SelectionController = $SelectionController


func _ready() -> void:
	_settings_dialog.bind(Game.settings)
	_main_menu.settings_requested.connect(_settings_dialog.open)
	if Game.session == null:
		if Game.has_save():
			_show_main_menu()
			return
		Game.new_game()
	_build(Game.session)


func _build(session: GameSession) -> void:
	_workshop.setup(session.data)
	_workshop.bind_production(session.production)
	_workshop.bind_workers(session.workers)
	_workshop.bind_time(session.time)
	_workshop.bind_facility(session.facility)
	_workshop.bind_managers(session.managers)
	_workshop.bind_retail(session.retail, session.facility.stage)
	session.day_closed.connect(_workshop.ship)
	_day_light.bind(session.time)
	_day_transition.bind(session.time)
	_camera.top_inset = HUD_HEIGHT
	_camera.set_bounds(_workshop.get_bounds_rect())
	_camera.fit_to(_workshop.get_world_rect())

	_hud.bind(session)
	_orders_panel.bind(session)
	_production_panel.bind(session)
	_roster_panel.bind(session)
	_station_panel.bind(session)
	_worker_picker.bind(session)
	_popups.clear()
	_offers_dialog.popups = _popups
	_day_end_screen.popups = _popups
	_day_end_screen.open_delay = DAY_END_DELAY
	_story_card.popups = _popups
	var intro_active := Game.intro_pending and not session.data.intro_pages.is_empty()
	Game.intro_pending = false
	if intro_active:
		_popups.request(_intro, _play_intro.bind(session), PopupQueue.PRIORITY_INTRO)
	_offers_dialog.bind(session)
	_shop_dialog.bind(session)
	_people_dialog.bind(session)
	_world_dialog.bind(session)
	_bank_dialog.bind(session)
	_day_end_screen.bind(session)
	_story_card.bind(session)
	_game_over_screen.bind(session)
	_selection.bind(session, _workshop, _roster_panel)
	_selection.selection_changed.connect(session.set_watched_worker)
	_selection.selection_changed.connect(_on_selection_changed)
	_setup_side_menu()

	_orders_panel.offers_requested.connect(_offers_dialog.open)
	_hud.shop_requested.connect(_shop_dialog.open)
	_hud.people_requested.connect(_people_dialog.open)
	_hud.world_requested.connect(_world_dialog.open)
	_hud.bank_requested.connect(_bank_dialog.open)
	_hud.settings_requested.connect(_settings_dialog.open)
	_settings_dialog.tutorial_reset_requested.connect(_start_tutorial.bind(session))
	if not Game.settings.tutorial_done and session.time.day == 1:
		if intro_active:
			_intro.finished.connect(_start_tutorial.bind(session), CONNECT_ONE_SHOT)
		else:
			_start_tutorial(session)
	Game.notification_requested.connect(_toast.show_message)
	session.candidates_lost.connect(
		func(names: Array[String]) -> void: _toast.show_message("Rakibe gitti: " + ", ".join(names))
	)
	session.managers.manager_left.connect(
		func(_id: StringName, reason: String) -> void:
			_toast.show_message("Bir yönetici ayrıldı: " + reason)
	)
	_game_over_screen.restart_requested.connect(_on_restart_requested)
	_workshop.world_resized.connect(_on_world_resized)
	_machine_slots.bind(session)
	_machine_slots.drag_started.connect(_selection.begin_drag)
	_machine_slots.drag_moved.connect(_selection.drag_to)
	_machine_slots.drag_dropped.connect(_selection.drop_at)
	_machine_slots.slot_tapped.connect(_selection.begin_placement)
	_selection.placement_changed.connect(_on_placement_changed)
	_selection.placement_failed.connect(_toast.show_message)
	_placement_banner.get_node("%CancelButton").pressed.connect(_on_banner_cancelled)
	_station_panel.move_requested.connect(_selection.begin_move)
	_station_panel.close_requested.connect(_selection.select_station.bind(&""))
	_station_panel.slot_pressed.connect(_worker_picker.open)
	_side_menu.tab_changed.connect(_on_drawer_changed)
	_selection.station_changed.connect(_on_station_changed)
	session.stage_advanced.connect(_on_stage_advanced)


func _play_intro(session: GameSession) -> void:
	var data := session.data
	_intro.play(data.intro_greeting, data.intro_pages, data.intro_signature)


func _start_tutorial(session: GameSession) -> void:
	var targets: Dictionary[String, Control] = {
		"slots": _station_panel.get_node("%Slots"),
		"start": _hud.get_node("%StartDayButton"),
		"production": _side_menu.tab_button("production"),
		"speed": _hud.get_node("%Speed4Button"),
	}
	_tutorial.covering_dialog = _worker_picker
	_tutorial.start(session, _selection, Game.settings, targets)


## Siparişler, Üretim ve Çalışanlar sağdaki menüden çekmece olarak açılır.
func _setup_side_menu() -> void:
	var panels: Dictionary[String, Control] = {
		"orders": _orders_panel,
		"production": _production_panel,
		"roster": _roster_panel,
		STATION_DRAWER: _station_panel,
	}
	var titles: Dictionary[String, String] = {
		"orders": "Siparişler",
		"production": "Üretim",
		"roster": "Çalışanlar",
	}
	_side_menu.setup(panels, titles)
	var economy := Game.session.economy
	var show_count := func() -> void: _side_menu.set_badge("orders", economy.offers.size())
	economy.offers_changed.connect(show_count)
	show_count.call()


## Atölyede bir işçi seçilince Çalışanlar çekmecesi açılır (değer tahminleri orada).
func _on_selection_changed(worker_id: StringName) -> void:
	if worker_id != &"":
		_side_menu.open("roster")


func _on_world_resized(rect: Rect2) -> void:
	_camera.set_bounds(_workshop.get_bounds_rect())
	_camera.fit_to(rect)


func _on_banner_cancelled() -> void:
	_selection.cancel_placement()
	_selection.select_station(&"")


## Seçili tezgahın penceresi sağda açılır; taşıma kipinde yerine üstteki şerit görünür.
func _on_station_changed(station_id: StringName, moving: bool) -> void:
	_placement_banner.visible = moving
	if moving:
		_placement_banner.get_node("%Label").text = (
			"%s: yeşil hücreye ya da yer değiştirmek için başka tezgaha dokun"
			% Game.session.data.stations[Game.session.facility.type_of(station_id)].display_name
		)
	if station_id != &"" and not moving:
		_station_panel.show_station(station_id)
		_side_menu.open(STATION_DRAWER)
	elif _side_menu.is_open(STATION_DRAWER):
		_side_menu.close()


## Başka çekmece açılınca tezgah seçimi kalkar.
func _on_drawer_changed(key: String) -> void:
	if key != STATION_DRAWER and not _selection.moving:
		_selection.select_station(&"")


func _on_placement_changed(type_id: StringName) -> void:
	_placement_banner.visible = type_id != &""
	if type_id != &"":
		var station := Game.session.data.stations[type_id]
		_placement_banner.get_node("%Label").text = (
			"%s: yeşil bir hücreye dokun" % station.display_name
		)


func _on_stage_advanced(_stage: int) -> void:
	var current := Game.session.facility.current_stage()
	if current != null:
		_toast.show_message("Atölye büyüdü: %s" % current.display_name)


## Kayıt varken açılışta menü gösterilir; oyun seçimden sonra sahne yeniden yüklenerek kurulur.
func _show_main_menu() -> void:
	for child in $UI.get_children():
		child.visible = child == _main_menu or child == _settings_dialog and child.visible
	UiAnim.open(_main_menu)
	_main_menu.continue_requested.connect(_on_continue_requested)
	_main_menu.new_game_requested.connect(_on_restart_requested)


func _on_continue_requested() -> void:
	if Game.continue_game() == null:
		Game.new_game()
	get_tree().reload_current_scene()


func _on_restart_requested() -> void:
	Game.new_game()
	get_tree().reload_current_scene()
