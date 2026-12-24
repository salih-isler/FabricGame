extends GutTest


func test_sorted_is_alphabetical() -> void:
	var ids := [&"murat", &"emre", &"hasan_usta", &"fatma"]
	assert_eq(IdSort.sorted(ids), [&"emre", &"fatma", &"hasan_usta", &"murat"] as Array[StringName])


func test_sorted_accepts_strings() -> void:
	assert_eq(IdSort.sorted(["b", "a"]), [&"a", &"b"] as Array[StringName])
