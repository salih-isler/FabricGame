extends Node
## Tek autoload ("Game"). Etkin oyun oturumunu, oyun saatini ve otomatik kaydı tutar.
## Sistemler autoload değildir; hepsi GameSession içindedir.
## Otomatik kayıt: her sabah, uygulama kapanırken ve (telefonda) arka plana alınırken.
## Oyun bitince kayıt silinir.

signal session_started(session: GameSession)
## Oyuncuya kısa bildirim (ana sahne gösterir).
signal notification_requested(text: String)

## Makine türü → çalışmaya başlarken çalan ses.
const MACHINE_SOUNDS: Dictionary[StringName, String] = {
	&"cutting": "saw",
	&"panel_saw": "saw",
	&"cnc": "saw",
	&"sanding": "sander",
	&"assembly": "hammer",
	&"upholstery": "hammer",
	&"painting": "spray",
	&"edge_bander": "spray",
}
## Sık çalan makine seslerinin düzeyi (dB).
const MACHINE_VOLUME_DB := -12.0

var session: GameSession
var clock: GameClock
var settings := GameSettings.new()
var audio: AudioManager
## Ana sahne yeni oyunu kurarken açılış mektubunu göstermeli mi?
var intro_pending := false
## Testler gerçek kayıt dosyasına dokunmasın diye kapatılabilir.
var autosave_enabled := true
var save_path := SaveSystem.DEFAULT_PATH


func _ready() -> void:
	clock = GameClock.new()
	clock.name = "GameClock"
	add_child(clock)
	# Testler oyuncunun gerçek ayarlarına dokunmasın.
	if _is_test_run():
		settings.path = "user://settings_test.cfg"
		settings.tutorial_done = true
	else:
		settings.load_from_disk()
	audio = AudioManager.new()
	audio.name = "Audio"
	add_child(audio)
	audio.apply_settings(settings)
	settings.changed.connect(_on_settings_changed)
	# Bütün düğmeler basılınca tık sesi çıkarır.
	get_tree().node_added.connect(_on_node_added)
	audio.play_music()


## Yeni oyun başlatır. Tohum verilmezse rastgele seçilir; aynı tohum aynı oyunu üretir.
## data verilmezse varsayılan veri yüklenir (testler değiştirilmiş veri verebilir).
func new_game(seed_value: int = randi(), data: GameData = null) -> GameSession:
	_attach(GameSession.new(seed_value, data))
	# Yeni oyunun başında babanın mektubu okunur (testlerde atlanır).
	intro_pending = not _is_test_run()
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
	intro_pending = false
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
	_connect_sounds(session)
	session_started.emit(session)


## Sesler oturumun sinyallerine Game'in yöntemleriyle bağlanır. Oturumu yakalayan lambda
## kullanılmaz: oturum kendi sinyaline kendini tutan bir fonksiyon bağlarsa referans döngüsü
## oluşur ve bellek serbest kalmaz.
func _connect_sounds(target: GameSession) -> void:
	target.production.job_started.connect(_sound_job_started)
	target.production.job_finished.connect(_sound_job_finished)
	target.production.defect_made.connect(_sound_defect_made)
	target.production.defect_fixed.connect(_sound_defect_fixed)
	target.machine_bought.connect(_sound_machine_bought)
	target.story.event_queued.connect(_sound_card)
	target.day_closed.connect(_sound_day_closed)
	target.time.day_started.connect(_sound_day_started)
	target.game_over.connect(_sound_game_over)


func _sound_job_started(_job: ProductionJob, station_id: StringName) -> void:
	if session == null or not session.production.stations.has(station_id):
		return
	var type_id := session.production.stations[station_id].type_id
	if MACHINE_SOUNDS.has(type_id):
		audio.play(MACHINE_SOUNDS[type_id], MACHINE_VOLUME_DB, 0.08)


func _sound_job_finished(_job: ProductionJob, _from: StringName) -> void:
	audio.play("place", -8.0)


func _sound_defect_made(_job: ProductionJob, _defect: ProductDefect) -> void:
	audio.play("defect", -4.0)


func _sound_defect_fixed(_job: ProductionJob, _defect: ProductDefect, _station: StringName) -> void:
	audio.play("fixed", -4.0)


func _sound_machine_bought(_placement: MachinePlacement) -> void:
	audio.play("place")


func _sound_card(_event: EventDef) -> void:
	audio.play("card", -2.0)


func _sound_day_closed(report: DayReport) -> void:
	audio.play("day_end", -4.0)
	if report.income > 0:
		audio.play("coin")


func _sound_day_started(_day: int) -> void:
	audio.play("day_start", -6.0)


func _sound_game_over(ending_id: StringName, _report: DayReport) -> void:
	var ending: EndingDef = session.data.endings.get(ending_id) if session != null else null
	audio.play("fail" if ending == null or ending.is_bad else "success")


func _play_click() -> void:
	audio.play("click", -6.0, 0.02)


static func _is_test_run() -> bool:
	for arg in OS.get_cmdline_args():
		if arg.contains("gut_cmdln"):
			return true
	return false


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		(node as BaseButton).pressed.connect(_play_click)


func _on_settings_changed() -> void:
	audio.apply_settings(settings)
	settings.save_to_disk()


func _on_phase_changed(phase: TimeSystem.Phase) -> void:
	if phase == TimeSystem.Phase.MORNING:
		save_now()


func _on_game_over() -> void:
	if autosave_enabled:
		SaveSystem.delete_save(save_path)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_now()
