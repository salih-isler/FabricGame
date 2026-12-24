class_name MainMenu
extends Control
## Açılış menüsü: kayıt varsa "Devam et" ve "Yeni oyun". Kayıt yoksa gösterilmez.

signal continue_requested
signal new_game_requested
signal settings_requested

@onready var _continue_button: Button = %ContinueButton
@onready var _new_game_button: Button = %NewGameButton


func _ready() -> void:
	_continue_button.pressed.connect(continue_requested.emit)
	_new_game_button.pressed.connect(new_game_requested.emit)
	%SettingsButton.pressed.connect(settings_requested.emit)
