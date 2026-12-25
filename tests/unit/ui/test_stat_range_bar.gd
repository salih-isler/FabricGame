extends GutTest
## Özellik çubuğu: kesin bilinen kısım yeşil dolar, tam bilinen değer o değere kadar dolar.

var _bar: StatRangeBar


func before_each() -> void:
	_bar = StatRangeBar.new()
	add_child_autofree(_bar)


func test_unknown_is_empty() -> void:
	_bar.known = false
	assert_eq(_bar.filled_to(), 0)
	assert_false(_bar.is_exact())


func test_range_fills_to_low_bound() -> void:
	_bar.known = true
	_bar.low = 60
	_bar.high = 90
	assert_eq(_bar.filled_to(), 60)
	assert_false(_bar.is_exact())


func test_exact_value_fills_to_value() -> void:
	_bar.known = true
	_bar.low = 45
	_bar.high = 45
	assert_true(_bar.is_exact())
	assert_eq(_bar.filled_to(), 45)
