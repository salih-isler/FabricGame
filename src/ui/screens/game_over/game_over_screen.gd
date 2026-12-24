class_name GameOverScreen
extends Control
## Oyun sonu ekranı: data/endings içindeki sonun başlığı ve metni, kısa özet ve "Yeniden başla".

signal restart_requested

const BAD_COLOR := Color(1.0, 0.55, 0.45)
const GOOD_COLOR := Color(0.98, 0.82, 0.45)

var _session: GameSession

@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _summary: Label = %Summary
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
		_title.add_theme_color_override("font_color", BAD_COLOR if ending.is_bad else GOOD_COLOR)
	else:
		_title.text = "Oyun bitti"
		_body.text = ""
	var economy := _session.economy
	_summary.text = (
		"%d. gün · Kasa %s · Tamamlanan sipariş %d · Kaçan %d · Hatalı ürün %d"
		% [
			_session.time.day,
			UiFormat.money(economy.money),
			economy.completed.size(),
			economy.failed.size(),
			_session.production.rejected.size(),
		]
	)
	UiAnim.open(self)
