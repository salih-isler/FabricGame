class_name GameOverScreen
extends Control
## Oyun sonu ekranı (iflas). "Yeniden başla" yeni bir oyun açar.

signal restart_requested

var _session: GameSession

@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _restart_button: Button = %RestartButton


func _ready() -> void:
	_restart_button.pressed.connect(restart_requested.emit)


func bind(session: GameSession) -> void:
	_session = session
	session.game_over.connect(_on_game_over)


func _on_game_over(reason: StringName, report: DayReport) -> void:
	if reason == GameSession.GAME_OVER_BANKRUPT:
		_title.text = "İflas"
		_body.text = (
			(
				"%d. günün sonunda %s borç taksiti ödenemedi. Kasada yalnızca %s vardı.\n\n"
				% [report.day, UiFormat.money(report.installment), UiFormat.money(report.money_end)]
			)
			+ "Amca atölyeyi ucuza sattı. Babanın tezgahları başkasının oldu."
		)
	show()
