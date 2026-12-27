class_name GameOverScreen
extends Control
## Oyun sonu ekranı: data/endings içindeki sonun başlığı ve metni, kısa özet ve "Yeniden başla".

signal restart_requested

const BAD_BAND := UiPalette.BAD
const GOOD_BAND := UiPalette.GOOD

var _session: GameSession

@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _band: PanelContainer = %Band
@onready var _restart_button: Button = %RestartButton


func _ready() -> void:
	_restart_button.pressed.connect(restart_requested.emit)


func bind(session: GameSession) -> void:
	_session = session
	session.game_over.connect(_on_game_over)


func _on_game_over(ending_id: StringName, _report: DayReport) -> void:
	var ending: EndingDef = _session.data.endings.get(ending_id)
	if ending != null:
		_title.text = ending.title
		_body.text = ending.text
		_paint_band(BAD_BAND if ending.is_bad else GOOD_BAND)
	else:
		_title.text = "Oyun bitti"
		_body.text = ""
	var economy := _session.economy
	%DayValue.text = str(_session.time.day)
	%MoneyValue.text = UiFormat.money(economy.money)
	%DoneValue.text = str(economy.completed.size())
	%MissedValue.text = str(economy.failed.size())
	%FaultyValue.text = str(_session.production.rejected.size())
	UiAnim.open(self)


func _paint_band(color: Color) -> void:
	var box := _band.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	box.bg_color = color
	_band.add_theme_stylebox_override("panel", box)
