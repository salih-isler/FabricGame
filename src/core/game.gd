extends Node
## Tek autoload ("Game"). Etkin oyun oturumunu, oyun saatini ve otomatik kaydı tutar.
## Sistemler autoload değildir; hepsi GameSession içindedir.
## Otomatik kayıt: her sabah, uygulama kapanırken ve (telefonda) arka plana alınırken.
## Oyun bitince kayıt silinir.

signal session_started(session: GameSession)
## Oyuncuya kısa bildirim (ana sahne gösterir).
signal notification_requested(text: String)

var session: GameSession
var clock: GameClock
## Testler gerçek kayıt dosyasına dokunmasın diye kapatılabilir.
var autosave_enabled := true
var save_path := SaveSystem.DEFAULT_PATH


func _ready() -> void:
	clock = GameClock.new()
	clock.name = "GameClock"
	add_child(clock)


## Yeni oyun başlatır. Tohum verilmezse rastgele seçilir; aynı tohum aynı oyunu üretir.
func new_game(seed_value: int = randi()) -> GameSession:
	_attach(GameSession.new(seed_value))
	return session


func notify(text: String) -> void:
	notification_requested.emit(text)


func has_save() -> bool:
	return SaveSystem.has_save(save_path)


## Kayıttan devam eder. Kayıt yoksa ya da bozuksa null döner (oturum değişmez).
func continue_game() -> GameSession:
	var loaded := SaveSystem.load_session(save_path)
	if loaded == null:
		return null
	_attach(loaded)
	return session


func save_now() -> void:
	if autosave_enabled and session != null and not session.is_over:
		SaveSystem.save(session, save_path)


func _attach(new_session: GameSession) -> void:
	session = new_session
	clock.session = session
	clock.seconds_per_game_minute = session.data.config.seconds_per_game_minute
	session.time.phase_changed.connect(_on_phase_changed)
	session.game_over.connect(_on_game_over.unbind(2))
	session_started.emit(session)


func _on_phase_changed(phase: TimeSystem.Phase) -> void:
	if phase == TimeSystem.Phase.MORNING:
		save_now()


func _on_game_over() -> void:
	if autosave_enabled:
		SaveSystem.delete_save(save_path)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_now()
