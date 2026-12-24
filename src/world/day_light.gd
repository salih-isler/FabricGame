class_name DayLight
extends CanvasModulate
## Günün saatine göre atölyenin ışığı: sabah serin beyaz, öğlen açık, öğleden sonra sıcak
## turuncu, akşam loş. Renk her karede hedefe yumuşakça kayar. Arayüzü etkilemez.

## Saat (dakika) → renk; aradaki saatlerde doğrusal karışım.
const KEYS: Array[Array] = [
	[7 * 60, Color(0.9, 0.93, 1.0)],
	[10 * 60, Color(1.0, 1.0, 0.98)],
	[14 * 60, Color(1.0, 0.98, 0.94)],
	[16 * 60 + 30, Color(1.0, 0.9, 0.78)],
	[18 * 60, Color(0.86, 0.76, 0.7)],
	[20 * 60, Color(0.6, 0.6, 0.75)],
]
const SMOOTHING := 2.0

var _time: TimeSystem


func bind(time: TimeSystem) -> void:
	_time = time
	color = target_color(time.minute_of_day)


static func target_color(minute: int) -> Color:
	if minute <= KEYS[0][0]:
		return KEYS[0][1]
	for i in range(1, KEYS.size()):
		if minute <= KEYS[i][0]:
			var a: Array = KEYS[i - 1]
			var b: Array = KEYS[i]
			var t := float(minute - a[0]) / float(b[0] - a[0])
			return (a[1] as Color).lerp(b[1], t)
	return KEYS[KEYS.size() - 1][1]


func _process(delta: float) -> void:
	if _time == null:
		return
	color = color.lerp(target_color(_time.minute_of_day), 1.0 - exp(-SMOOTHING * delta))
