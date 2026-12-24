class_name DataReader
extends RefCounted
## JSON'dan gelen sözlükten tipli alan okur. Hatalı alanda varsayılan değer döndürür ve hatayı
## kaydeder; ilk hatada durmaz, böylece bir dosyadaki bütün sorunlar tek seferde görülür.

var errors: Array[String] = []
var _context: String


func _init(context: String) -> void:
	_context = context


func has_errors() -> bool:
	return not errors.is_empty()


func add_error(message: String) -> void:
	errors.append("%s: %s" % [_context, message])


func read_string(data: Dictionary, key: String) -> String:
	var value: Variant = data.get(key)
	if value is String and not (value as String).is_empty():
		return value
	add_error("'%s' boş olmayan metin olmalı" % key)
	return ""


func read_int(data: Dictionary, key: String, min_value: int, max_value: int) -> int:
	var value: Variant = data.get(key)
	if not (value is float or value is int) or float(value) != floorf(float(value)):
		add_error("'%s' tam sayı olmalı" % key)
		return min_value
	var number := int(value)
	if number < min_value or number > max_value:
		add_error("'%s' %d ile %d arasında olmalı (%d)" % [key, min_value, max_value, number])
		return clampi(number, min_value, max_value)
	return number


func read_float(data: Dictionary, key: String, min_value: float, max_value: float) -> float:
	var value: Variant = data.get(key)
	if not (value is float or value is int):
		add_error("'%s' sayı olmalı" % key)
		return min_value
	var number := float(value)
	if number < min_value or number > max_value:
		add_error("'%s' %s ile %s arasında olmalı (%s)" % [key, min_value, max_value, number])
		return clampf(number, min_value, max_value)
	return number


func read_dict(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	if value is Dictionary:
		return value
	add_error("'%s' nesne olmalı" % key)
	return {}


func read_array(data: Dictionary, key: String, allow_empty: bool = false) -> Array:
	var value: Variant = data.get(key)
	if value is Array and (allow_empty or not (value as Array).is_empty()):
		return value
	add_error("'%s' %sliste olmalı" % [key, "" if allow_empty else "boş olmayan "])
	return []


func read_string_array(data: Dictionary, key: String, allow_empty: bool = true) -> Array[String]:
	var result: Array[String] = []
	for item in read_array(data, key, allow_empty):
		if item is String:
			result.append(item)
		else:
			add_error("'%s' içinde metin olmayan öğe var" % key)
	return result


func read_color(data: Dictionary, key: String) -> Color:
	var text := read_string(data, key)
	if text.is_empty():
		return Color.MAGENTA
	if not Color.html_is_valid(text):
		add_error("'%s' geçerli bir renk değil (%s)" % [key, text])
		return Color.MAGENTA
	return Color.html(text)


## Alan yoksa varsayılanı döndürür; varsa metin olmalıdır.
func read_optional_string(data: Dictionary, key: String, default_value: String) -> String:
	if not data.has(key):
		return default_value
	return read_string(data, key)


## Alan yoksa varsayılanı döndürür; varsa geçerli bir renk olmalıdır.
func read_optional_color(data: Dictionary, key: String, default_value: Color) -> Color:
	if not data.has(key):
		return default_value
	return read_color(data, key)


## "08:30" biçimindeki saati günün dakikasına çevirir.
func read_clock(data: Dictionary, key: String) -> int:
	var text := read_string(data, key)
	var parts := text.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		if not text.is_empty():
			add_error("'%s' SS:DD biçiminde olmalı (%s)" % [key, text])
		return 0
	var hours := parts[0].to_int()
	var minutes := parts[1].to_int()
	if hours < 0 or hours > 23 or minutes < 0 or minutes > 59:
		add_error("'%s' geçersiz saat (%s)" % [key, text])
		return 0
	return hours * 60 + minutes


func read_vector2i(data: Dictionary, key: String, min_value: int, max_value: int) -> Vector2i:
	var items := read_array(data, key)
	if items.size() != 2:
		add_error("'%s' iki sayılık liste olmalı" % key)
		return Vector2i(min_value, min_value)
	var pair := {"x": items[0], "y": items[1]}
	return Vector2i(
		read_int(pair, "x", min_value, max_value), read_int(pair, "y", min_value, max_value)
	)
