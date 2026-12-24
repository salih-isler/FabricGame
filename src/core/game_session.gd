class_name GameSession
extends RefCounted
## Bir oyunun bütün durumu: sistemlerin sahibidir ve her oyun dakikasında onları sırayla işletir.
## Node değildir; testlerde sahne olmadan oluşturulabilir.

var seed_value: int
var rng := RandomNumberGenerator.new()
var time: TimeSystem


func _init(p_seed: int) -> void:
	seed_value = p_seed
	rng.seed = p_seed
	time = TimeSystem.new()


## Bir oyun dakikası. Yeni sistemler eklendikçe burada sırayla çağrılır.
func tick_minute() -> void:
	time.advance_minute()
