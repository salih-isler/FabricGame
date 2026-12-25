class_name PopupQueue
extends Node
## Kendiliğinden açılan pencereler (hikaye kartı, gün sonu, sabah teklifleri) üst üste binmesin:
## aynı anda yalnız biri açık olur, o kapanınca sıradaki açılır. Aynı karede gelen istekler
## önceliğe göre sıralanır (yüksek önce). Oyuncunun düğmeyle açtığı pencereler sıraya girmez.

## Kart önce gelir: gün sonu ekranının "Sonraki gün" düğmesi bekleyen kart varken kilitlidir.
## Açılış mektubu her şeyden önce gelir.
const PRIORITY_INTRO := 100
const PRIORITY_STORY := 30
const PRIORITY_DAY_END := 20
const PRIORITY_OFFERS := 10

## [pencere, açan fonksiyon, öncelik, sıra no]
var _waiting: Array[Array] = []
var _current: Control
var _counter := 0


## Pencereyi sıraya koyar; sırası gelince opener çağrılır. Zaten sıradaysa tekrar eklenmez.
func request(dialog: Control, opener: Callable, priority: int) -> void:
	if dialog == _current and UiAnim.is_shown(dialog):
		return
	for item in _waiting:
		if item[0] == dialog:
			return
	_counter += 1
	_waiting.append([dialog, opener, priority, _counter])


## Bekleyen ya da açık bir sıralı pencere var mı?
func is_busy() -> bool:
	return not _waiting.is_empty() or (_current != null and UiAnim.is_shown(_current))


func clear() -> void:
	_waiting.clear()
	_current = null


func _process(_delta: float) -> void:
	if _current != null and is_instance_valid(_current) and UiAnim.is_shown(_current):
		return
	_current = null
	if _waiting.is_empty():
		return
	_waiting.sort_custom(_before)
	var item: Array = _waiting.pop_front()
	if not is_instance_valid(item[0]):
		return
	_current = item[0]
	(item[1] as Callable).call()
	# Açan fonksiyon vazgeçtiyse (ör. artık teklif yok) sıradakine geçilir.
	if not UiAnim.is_shown(_current):
		_current = null


static func _before(a: Array, b: Array) -> bool:
	if a[2] != b[2]:
		return a[2] > b[2]
	return a[3] < b[3]
