class_name TutorialOverlay
extends Control
## İlk gün öğreticisi (görev 5.4): adım adım ne yapılacağını söyler, ilgili düğme ya da paneli
## nabız gibi atan bir çerçeveyle gösterir. Her adım oyuncu onu yapınca kendiliğinden geçer.
## Dokunmayı engellemez; yalnız kendi düğmeleri tıklanır. "Atla" öğreticiyi kapatır.

signal finished

const FRAME_COLOR := Color(1.0, 0.82, 0.3)
const FRAME_PADDING := 6.0

var step := 0
## Bu pencere açıkken hedef çerçevesi çizilmez (hedef onun altında kalır).
var covering_dialog: Control
var _session: GameSession
var _selection: SelectionController
var _settings: GameSettings
## Adım: [metin, hedef düğüm yolu (UI içinde, boş = yok), koşul (Callable -> bool)]
var _steps: Array = []
var _targets: Dictionary[String, Control] = {}
var _time := 0.0

@onready var _panel: PanelContainer = %Panel
@onready var _text: Label = %Text
@onready var _progress: Label = %Progress
@onready var _skip_button: Button = %SkipButton
@onready var _ok_button: Button = %OkButton


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_button.pressed.connect(_finish)
	_ok_button.pressed.connect(_advance)
	hide()


## targets: adım hedeflerinin ad → düğüm eşlemesi (ana sahne verir).
func start(
	session: GameSession,
	selection: SelectionController,
	settings: GameSettings,
	targets: Dictionary[String, Control]
) -> void:
	_session = session
	_selection = selection
	_settings = settings
	_targets = targets
	_steps = [
		["Önce kartı oku ve bir seçim yap.", "", _card_done],
		["Teklifler penceresinden bir siparişi kabul et.", "orders", _offers_answered],
		["Atölyede bir tezgaha dokun: penceresi sağda açılır.", "", _station_selected],
		[
			"Tezgah penceresinde + kutusuna dokun ve listeden bir çalışan seç: tezgaha yürür.",
			"slots",
			_one_assigned
		],
		[
			"Dört tezgahın hepsine birer işçi koy. Kim nerede iyi? İzleyerek öğreneceksin.",
			"slots",
			_all_assigned
		],
		["Günü başlat.", "start", _day_started],
		[
			"Sağdaki Üretim menüsünden bir ürünü üretime al. Malzeme parası kasadan çıkar.",
			"production",
			_producing
		],
		["Zamanı hızlandırmak için 2× ya da 4×'e dokun.", "speed", _sped_up],
		[
			(
				"Bir çalışana dokununca sağda değerlerinin tahmini görünür; izledikçe daralır. "
				+ "Gün sonunda biten ürünler siparişlere teslim edilir. Bol şans!"
			),
			"",
			Callable()
		],
	]
	# Hikaye kapalıysa ya da kart yoksa "kartı oku" adımı atlanır.
	if not _session.story.has_pending():
		_steps.pop_front()
	step = 0
	show()
	_show_step()


func is_running() -> bool:
	return visible


func _process(delta: float) -> void:
	if not visible or _session == null:
		return
	_time += delta
	var condition: Callable = _steps[step][2]
	if condition.is_valid() and condition.call():
		_advance()
	queue_redraw()


func _draw() -> void:
	var target := _current_target()
	if target == null or not target.is_visible_in_tree():
		return
	if covering_dialog != null and covering_dialog.visible:
		return
	var rect := target.get_global_rect().grow(FRAME_PADDING)
	rect.position -= get_global_rect().position
	var pulse := 0.6 + 0.4 * sin(_time * 5.0)
	draw_rect(rect, Color(FRAME_COLOR, pulse), false, 4.0)


func _current_target() -> Control:
	var key: String = _steps[step][1]
	return _targets.get(key) if key != "" else null


func _show_step() -> void:
	_text.text = _steps[step][0]
	_progress.text = "%d/%d" % [step + 1, _steps.size()]
	var last := step == _steps.size() - 1
	_ok_button.visible = last
	_skip_button.visible = not last
	_panel.pivot_offset = _panel.size / 2.0
	_panel.scale = Vector2.ONE * 0.9
	(
		create_tween()
		. tween_property(_panel, "scale", Vector2.ONE, 0.25)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	queue_redraw()


func _advance() -> void:
	if step >= _steps.size() - 1:
		_finish()
		return
	step += 1
	_show_step()


func _finish() -> void:
	_settings.set_tutorial_done(true)
	hide()
	finished.emit()


func _card_done() -> bool:
	return not _session.story.has_pending()


## Bütün teklifler reddedildiyse de geçilir; yoksa öğretici burada takılırdı.
func _offers_answered() -> bool:
	return not _session.economy.accepted.is_empty() or _session.economy.offers.is_empty()


func _station_selected() -> bool:
	return _selection.selected_station != &"" or _assigned_count() > 0


func _one_assigned() -> bool:
	return _assigned_count() > 0


func _all_assigned() -> bool:
	return _assigned_count() >= mini(4, _session.production.stations.size())


func _day_started() -> bool:
	return _session.time.phase != TimeSystem.Phase.MORNING


func _producing() -> bool:
	return _session.production.jobs_in_progress() > 0 or not _session.production.finished.is_empty()


func _sped_up() -> bool:
	return _session.time.speed >= 2


func _assigned_count() -> int:
	var total := 0
	for worker in _session.workers.worker_list():
		if worker.is_assigned():
			total += 1
	return total
