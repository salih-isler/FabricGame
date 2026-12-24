extends GutTest
## data/ altındaki her veri dosyasının okunabildiğini doğrular.
## Veri biçimi görev 1.2'de kesinleşince zorunlu alan kontrolleri eklenecek.

const DATA_DIR := "res://data/"
const JSON_EXTENSION := "json"
const RESOURCE_EXTENSIONS: Array[String] = ["tres", "res"]


func test_json_files_parse() -> void:
	var files := _find_files(DATA_DIR, [JSON_EXTENSION])
	if files.is_empty():
		pass_test("data/ içinde henüz JSON dosyası yok")
		return
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var json := JSON.new()
		var error := json.parse(text)
		assert_eq(
			error, OK, "%s satır %d: %s" % [path, json.get_error_line(), json.get_error_message()]
		)


func test_resource_files_load() -> void:
	var files := _find_files(DATA_DIR, RESOURCE_EXTENSIONS)
	if files.is_empty():
		pass_test("data/ içinde henüz kaynak dosyası yok")
		return
	for path in files:
		assert_not_null(load(path), "%s yüklenemedi" % path)


func _find_files(dir_path: String, extensions: Array[String]) -> Array[String]:
	var found: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return found
	for file_name in dir.get_files():
		if file_name.get_extension() in extensions:
			found.append(dir_path.path_join(file_name))
	for sub_dir in dir.get_directories():
		found.append_array(_find_files(dir_path.path_join(sub_dir), extensions))
	return found
