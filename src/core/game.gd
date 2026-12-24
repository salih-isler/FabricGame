extends Node
## Tek autoload ("Game"). Etkin oyun oturumunu ve oyun saatini tutar.
## Sistemler autoload değildir; hepsi GameSession içindedir.

signal session_started(session: GameSession)

var session: GameSession
var clock: GameClock


func _ready() -> void:
	clock = GameClock.new()
	clock.name = "GameClock"
	add_child(clock)


## Yeni oyun başlatır. Tohum verilmezse rastgele seçilir; aynı tohum aynı oyunu üretir.
func new_game(seed_value: int = randi()) -> GameSession:
	session = GameSession.new(seed_value)
	clock.session = session
	clock.seconds_per_game_minute = session.data.config.seconds_per_game_minute
	session_started.emit(session)
	return session
