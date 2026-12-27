class_name ConfirmDialog
extends Control
## Geri alınamayan bir işten önce "Emin misin?" sorar. İş yalnız kırmızı düğmeyle yapılır;
## "Vazgeç" pencereyi kapatır.

var _action: Callable

@onready var _title: Label = %Title
@onready var _detail: Label = %Detail
@onready var _cancel_button: Button = %CancelButton
@onready var _action_button: Button = %ActionButton


func _ready() -> void:
	_cancel_button.pressed.connect(_close)
	_action_button.pressed.connect(_on_action_pressed)


## action: kullanıcı onaylarsa bir kez çağrılır.
func ask(title: String, detail: String, action_text: String, action: Callable) -> void:
	_title.text = title
	_detail.text = detail
	_action_button.text = action_text
	_action = action
	UiAnim.open(self)


func _close() -> void:
	_action = Callable()
	UiAnim.close(self)


func _on_action_pressed() -> void:
	var action := _action
	_close()
	if action.is_valid():
		action.call()
