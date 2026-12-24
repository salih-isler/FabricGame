extends Node2D
## Giriş sahnesi: oyun oturumunu başlatır, dünyayı, kamerayı ve arayüzü birbirine bağlar.

@onready var _workshop: Workshop = $Workshop
@onready var _camera: WorkshopCamera = $WorkshopCamera
@onready var _hud: Hud = $UI/Hud
@onready var _orders_panel: OrdersPanel = $UI/OrdersPanel
@onready var _production_panel: ProductionPanel = $UI/ProductionPanel
@onready var _roster_panel: RosterPanel = $UI/RosterPanel
@onready var _offers_dialog: OffersDialog = $UI/OffersDialog
@onready var _shop_dialog: ShopDialog = $UI/ShopDialog
@onready var _day_end_screen: DayEndScreen = $UI/DayEndScreen
@onready var _story_card: StoryCard = $UI/StoryCard
@onready var _game_over_screen: GameOverScreen = $UI/GameOverScreen
@onready var _selection: SelectionController = $SelectionController


func _ready() -> void:
	var session: GameSession = Game.session if Game.session != null else Game.new_game()

	_workshop.setup(session.data)
	_workshop.bind_production(session.production)
	_workshop.bind_workers(session.workers)
	_workshop.bind_time(session.time)
	_camera.set_bounds(_workshop.get_world_rect())
	_camera.fit_to(_workshop.get_world_rect())

	_hud.bind(session)
	_orders_panel.bind(session)
	_production_panel.bind(session)
	_roster_panel.bind(session)
	_offers_dialog.bind(session)
	_shop_dialog.bind(session)
	_day_end_screen.bind(session)
	_story_card.bind(session)
	_game_over_screen.bind(session)
	_selection.bind(session, _workshop, _roster_panel)

	_orders_panel.offers_requested.connect(_offers_dialog.open)
	_hud.shop_requested.connect(_shop_dialog.open)
	_game_over_screen.restart_requested.connect(_on_restart_requested)


func _on_restart_requested() -> void:
	Game.new_game()
	get_tree().reload_current_scene()
