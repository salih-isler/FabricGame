extends GutTest
## Projenin temel ayarlarının yanlışlıkla değişmediğini doğrular.

const MAIN_SCENE_PATH := "res://src/main/main.tscn"
const EXPECTED_WIDTH := 1280
const EXPECTED_HEIGHT := 720
const COMPATIBILITY_RENDERER := "gl_compatibility"
# DisplayServer.SCREEN_SENSOR_LANDSCAPE
const SENSOR_LANDSCAPE := 4


func test_main_scene_is_configured() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), MAIN_SCENE_PATH)


func test_main_scene_loads() -> void:
	var scene: PackedScene = load(MAIN_SCENE_PATH)
	assert_not_null(scene, "Ana sahne yüklenemedi")
	var instance: Node = scene.instantiate()
	assert_not_null(instance, "Ana sahne örneklenemedi")
	instance.free()


func test_renderer_is_compatibility() -> void:
	assert_eq(
		ProjectSettings.get_setting("rendering/renderer/rendering_method"), COMPATIBILITY_RENDERER
	)
	assert_eq(
		ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile"),
		COMPATIBILITY_RENDERER
	)


func test_base_resolution() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), EXPECTED_WIDTH)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), EXPECTED_HEIGHT)


func test_orientation_is_landscape() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), SENSOR_LANDSCAPE)


func test_touch_is_emulated_from_mouse() -> void:
	assert_true(ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse"))
