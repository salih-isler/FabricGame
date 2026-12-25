class_name AudioManager
extends Node
## Müzik ve ses efektleri (görev 5.3). Ses dosyaları tools/audio/generate_sounds.py ile
## sentezlenir. Müzik ve efektler ayrı veri yollarındadır (Music, SFX); düzeyler ayarlardan gelir.
## Aynı efekt çok sık çalınırsa (4× hızda) seyreltilir.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_PATH := "res://assets/audio/music/workshop_loop.wav"
const POOL_SIZE := 8
## Aynı efektin iki çalınışı arasındaki en kısa süre (gerçek saniye).
const MIN_REPEAT_SECONDS := 0.12
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const SFX_NAMES: Array[String] = [
	"click",
	"coin",
	"saw",
	"sander",
	"hammer",
	"spray",
	"defect",
	"fixed",
	"card",
	"place",
	"day_start",
	"day_end",
	"success",
	"fail",
]

var _streams: Dictionary[String, AudioStream] = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last_played: Dictionary[String, float] = {}
var _music: AudioStreamPlayer
var _clock := 0.0


func _ready() -> void:
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)
	for sfx_name in SFX_NAMES:
		var path := SFX_DIR + sfx_name + ".wav"
		if ResourceLoader.exists(path):
			_streams[sfx_name] = load(path)
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_SFX
		add_child(player)
		_pool.append(player)
	_music = AudioStreamPlayer.new()
	_music.bus = BUS_MUSIC
	if ResourceLoader.exists(MUSIC_PATH):
		_music.stream = load(MUSIC_PATH)
	_music.finished.connect(_music.play)
	add_child(_music)


func _process(delta: float) -> void:
	_clock += delta


## Çıkışta çalmakta olan sesler kaynaklarını bırakır (yoksa sızıntı uyarısı çıkar).
func _exit_tree() -> void:
	_music.stop()
	_music.stream = null
	for player in _pool:
		player.stop()
		player.stream = null


func apply_settings(settings: GameSettings) -> void:
	_set_bus_volume(&"Master", settings.master_volume)
	_set_bus_volume(BUS_MUSIC, settings.music_volume)
	_set_bus_volume(BUS_SFX, settings.sfx_volume)


## Ses sürücüsü yoksa (başsız çalışma, CI) müzik başlatılmaz; sahte sürücü çalmayı hiç
## bitirmediğinden çıkışta kaynak sızıntısı uyarısı verirdi.
func play_music() -> void:
	if AudioServer.get_driver_name() == "Dummy":
		return
	if _music.stream != null and not _music.playing:
		_music.play()


## Efekt çalar; pitch_variation küçük farklılık katar ki tekrar eden sesler doğal duyulsun.
func play(sfx_name: String, volume_db: float = 0.0, pitch_variation: float = 0.05) -> void:
	# Ses sürücüsü yoksa (başsız çalışma) çalınmaz: sahte sürücü çalmayı bitirmez, sızıntı olur.
	if not _streams.has(sfx_name) or AudioServer.get_driver_name() == "Dummy":
		return
	if _clock - _last_played.get(sfx_name, -1.0) < MIN_REPEAT_SECONDS:
		return
	_last_played[sfx_name] = _clock
	var player := _pool[_next]
	_next = (_next + 1) % _pool.size()
	player.stream = _streams[sfx_name]
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.play()


func has_sound(sfx_name: String) -> bool:
	return _streams.has(sfx_name)


func _ensure_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, &"Master")


static func _set_bus_volume(bus_name: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)))
