extends GutTest

var _reader: DataReader


func before_each() -> void:
	_reader = DataReader.new("test.json")


func test_read_string() -> void:
	assert_eq(_reader.read_string({"a": "x"}, "a"), "x")
	assert_false(_reader.has_errors())
	assert_eq(_reader.read_string({"a": ""}, "a"), "")
	assert_eq(_reader.read_string({}, "a"), "")
	assert_eq(_reader.errors.size(), 2)


func test_read_int_accepts_whole_json_numbers() -> void:
	# JSON sayıları Godot'ya float olarak gelir.
	assert_eq(_reader.read_int({"n": 5.0}, "n", 0, 10), 5)
	assert_false(_reader.has_errors())


func test_read_int_rejects_fraction_and_range() -> void:
	_reader.read_int({"n": 5.5}, "n", 0, 10)
	assert_eq(_reader.read_int({"n": 50.0}, "n", 0, 10), 10, "Sınıra kırpılmalı")
	assert_eq(_reader.errors.size(), 2)


func test_read_clock() -> void:
	assert_eq(_reader.read_clock({"t": "08:30"}, "t"), 510)
	assert_false(_reader.has_errors())
	_reader.read_clock({"t": "25:00"}, "t")
	_reader.read_clock({"t": "sabah"}, "t")
	assert_eq(_reader.errors.size(), 2)


func test_read_color() -> void:
	assert_eq(_reader.read_color({"c": "#ff0000"}, "c"), Color(1, 0, 0))
	assert_eq(_reader.read_color({"c": "kirmizi"}, "c"), Color.MAGENTA)
	assert_eq(_reader.errors.size(), 1)


func test_read_vector2i() -> void:
	assert_eq(_reader.read_vector2i({"v": [3.0, 4.0]}, "v", 0, 10), Vector2i(3, 4))
	assert_false(_reader.has_errors())


func test_errors_include_context() -> void:
	_reader.read_string({}, "name")
	assert_string_starts_with(_reader.errors[0], "test.json: ")
