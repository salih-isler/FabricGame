extends GutTest
## Düğme renkleri anlam taşır: onay yeşil, çıkarma ve iptal kırmızı, kalanı nötr.

const THEME := preload("res://src/ui/theme/main_theme.tres")
const CONFIRM := &"ConfirmButton"
const DANGER := &"DangerButton"


func test_confirm_is_green_and_danger_is_red() -> void:
	var confirm: StyleBoxFlat = THEME.get_stylebox("normal", CONFIRM)
	var danger: StyleBoxFlat = THEME.get_stylebox("normal", DANGER)
	assert_gt(confirm.bg_color.g, confirm.bg_color.r + 0.2)
	assert_gt(danger.bg_color.r, danger.bg_color.g + 0.2)


func test_scene_buttons_use_their_meaning() -> void:
	var expected: Dictionary[String, Array] = {
		"res://src/ui/hud/hud.tscn": ["StartDayButton", CONFIRM],
		"res://src/ui/hud/placement_banner.tscn": ["CancelButton", DANGER],
		"res://src/ui/dialogs/worker_picker/worker_picker_dialog.tscn": ["FreeButton", DANGER],
		"res://src/ui/dialogs/offers/offers_dialog.tscn": ["CloseButton", &""],
	}
	for path in expected:
		var scene: Node = (load(path) as PackedScene).instantiate()
		var button: Button = scene.find_child(expected[path][0])
		assert_eq(button.theme_type_variation, expected[path][1], path)
		scene.free()
