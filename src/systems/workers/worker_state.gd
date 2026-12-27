class_name WorkerState
extends RefCounted
## Bir işçinin oyun içindeki anlık durumu. Tanım (WorkerDef) değişmez; bu sınıf değişir.

const MORALE_MIN := 0.0
const MORALE_MAX := 100.0

var definition: WorkerDef
## Atandığı istasyon; boştaysa &"".
var station_id: StringName = &""
## Tezgahtaki yeri (0: ilk kutu).
var slot := 0
## 0 (dinç) ile 1 (bitkin) arası. Her sabah sıfırlanır.
var fatigue: float = 0.0
## Anlık moral, 0–100. Olaylar ve etkilerle değişir, geceleri olağan değerine yaklaşır.
var morale: float
## Moladaysa kalan dakika.
var break_left: int = 0
## Ürün taşıyor; bu sırada tezgahında çalışmaz.
var hauling := false
## Günlük maaş (işe alırken anlaşılan; ilk ekip için veri dosyasındaki).
var wage: int
## Söz verilen yan haklar.
var perks: Array[StringName] = []
## Babadan kalan ilk ekipten mi (sonlar için önemli).
var original := true
## Bugün çalışılan dakika ("fast_learner" deneyimi için).
var worked_today: int = 0
## Hızlı öğrenen işçinin biriktirdiği deneyim günü (kayda girer).
var experience_days: int = 0


func _init(p_definition: WorkerDef) -> void:
	definition = p_definition
	morale = definition.stat(&"morale")
	wage = definition.daily_wage


func id() -> StringName:
	return definition.id


func is_assigned() -> bool:
	return station_id != &""


func is_on_break() -> bool:
	return break_left > 0


func change_morale(amount: float) -> void:
	morale = clampf(morale + amount, MORALE_MIN, MORALE_MAX)
