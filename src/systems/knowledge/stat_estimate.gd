class_name StatEstimate
extends RefCounted
## Oyuncunun bir işçinin bir değeri hakkında bildikleri: bilinmiyor ya da [low, high] aralığı.
## Gerçek değer her zaman aralığın içindedir.

var known := false
var low: int = 0
var high: int = 100
## Bu değer için biriken gözlem dakikası.
var observed: float = 0.0
## Bir sonraki daralmanın olacağı gözlem dakikası.
var next_shrink_at: float = 0.0


func width() -> int:
	return high - low


func text() -> String:
	if not known:
		return "?"
	if low == high:
		return str(low)
	return "%d–%d" % [low, high]


func contains(value: int) -> bool:
	return known and value >= low and value <= high
