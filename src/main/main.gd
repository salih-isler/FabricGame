extends Node2D
## Giriş sahnesi: oyun oturumunu başlatır, dünyayı, kamerayı ve arayüzü birbirine bağlar.

@onready var _workshop: Workshop = $Workshop
@onready var _camera: WorkshopCamera = $WorkshopCamera
@onready var _hud: Hud = $UI/Hud
@onready var _day_end_screen: DayEndScreen = $UI/DayEndScreen


func _ready() -> void:
	var session: GameSession = Game.session if Game.session != null else Game.new_game()

	_workshop.rebuild(session.data.config.workshop_size)
	_camera.set_bounds(_workshop.get_world_rect())
	_camera.fit_to(_workshop.get_world_rect())

	_hud.bind(session)
	_day_end_screen.bind(session)
