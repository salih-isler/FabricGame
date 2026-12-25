class_name GameClock
extends Node
## Gerçek zamanı oyun dakikalarına çevirir. Hız çarpanı ne olursa olsun simülasyon
## hep 1 dakikalık sabit adımlarla ilerler; böylece sonuç kare hızından bağımsızdır.

## 1× hızda bir oyun dakikasının gerçek süresi (saniye). Oyunda veriden gelir
## (1.2 sn → 10 saatlik mesai 12 dk).
@export var seconds_per_game_minute: float = 0.4
## Bir karede işlenecek en fazla dakika: takılan bir karede simülasyonun sıçramasını sınırlar.
@export var max_minutes_per_frame: int = 30

var session: GameSession
var _accumulator := 0.0


func _process(delta: float) -> void:
	advance(delta)


## Geçen gerçek süreye göre gereken sayıda oyun dakikası işletir.
## İşletilen dakika sayısını döndürür.
func advance(delta: float) -> int:
	if session == null or not session.time.is_running():
		_accumulator = 0.0
		return 0
	_accumulator += delta * session.time.speed
	var steps := 0
	while _accumulator >= seconds_per_game_minute and steps < max_minutes_per_frame:
		_accumulator -= seconds_per_game_minute
		session.tick_minute()
		steps += 1
		if not session.time.is_running():
			_accumulator = 0.0
			break
	return steps
