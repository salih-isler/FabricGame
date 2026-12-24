class_name IdSort
extends RefCounted
## Kimlik (StringName) listelerini alfabetik sıralar.
## Godot'da StringName dizileri sort() ile metne göre değil iç sıraya göre dizilir; bu da
## çalıştırmadan çalıştırmaya değişebilir. Belirlenimci (tekrarlanabilir) oyun için her yerde
## bu yardımcı kullanılır.


static func sorted(ids: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for id in ids:
		result.append(StringName(id))
	result.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return result
