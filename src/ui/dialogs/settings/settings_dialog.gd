class_name SettingsDialog
extends Control
## Ayarlar: ana ses, müzik ve efekt düzeyleri; öğreticiyi yeniden gösterme.

signal tutorial_reset_requested

var _settings: GameSettings

@onready var _master: HSlider = %MasterSlider
@onready var _music: HSlider = %MusicSlider
@onready var _sfx: HSlider = %SfxSlider
@onready var _tutorial_button: Button = %TutorialButton
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_close_button.pressed.connect(func() -> void: UiAnim.close(self))
	for slider in [_master, _music, _sfx]:
		slider.value_changed.connect(_on_slider_changed.unbind(1))
	_tutorial_button.pressed.connect(_on_tutorial_pressed)


func bind(settings: GameSettings) -> void:
	_settings = settings


func open() -> void:
	_master.set_value_no_signal(_settings.master_volume * 100.0)
	_music.set_value_no_signal(_settings.music_volume * 100.0)
	_sfx.set_value_no_signal(_settings.sfx_volume * 100.0)
	_show_values()
	UiAnim.open(self)


func _show_values() -> void:
	%MasterValue.text = str(roundi(_master.value))
	%MusicValue.text = str(roundi(_music.value))
	%SfxValue.text = str(roundi(_sfx.value))


func _on_slider_changed() -> void:
	_show_values()
	_settings.set_volumes(_master.value / 100.0, _music.value / 100.0, _sfx.value / 100.0)


func _on_tutorial_pressed() -> void:
	_settings.set_tutorial_done(false)
	tutorial_reset_requested.emit()
	UiAnim.close(self)
