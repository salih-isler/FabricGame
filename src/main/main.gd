extends Node2D
## Giriş sahnesi: atölyeyi ve kamerayı birbirine bağlar.

@onready var _workshop: Workshop = $Workshop
@onready var _camera: WorkshopCamera = $WorkshopCamera


func _ready() -> void:
	_camera.set_bounds(_workshop.get_world_rect())
	_camera.fit_to(_workshop.get_world_rect())
