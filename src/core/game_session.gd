class_name GameSession
extends RefCounted
## Bir oyunun bütün durumu: sistemlerin sahibidir ve her oyun dakikasında onları sırayla işletir.
## Node değildir; testlerde sahne olmadan oluşturulabilir.

var seed_value: int
var rng := RandomNumberGenerator.new()
var data: GameData
var time: TimeSystem
var production: ProductionSystem
var workers: WorkerSystem


## p_data verilmezse data/ klasöründeki varsayılan veriler kullanılır.
func _init(p_seed: int, p_data: GameData = null) -> void:
	seed_value = p_seed
	rng.seed = p_seed
	data = p_data if p_data != null else GameData.load_default()
	time = TimeSystem.new(data.config.work_start, data.config.work_end)
	production = ProductionSystem.new(data)
	var station_ids: Array[StringName] = []
	station_ids.assign(production.stations.keys())
	workers = WorkerSystem.new(data, station_ids)
	production.workers = workers
	production.rng.seed = rng.randi()


## Bir oyun dakikası. Yeni sistemler eklendikçe burada sırayla çağrılır.
func tick_minute() -> void:
	if time.advance_minute():
		production.tick_minute()
