extends GutTest


func test_pan_moves_camera_opposite_to_drag() -> void:
	assert_eq(CameraMath.pan(Vector2(100, 100), Vector2(10, -20), 1.0), Vector2(90, 120))


func test_pan_scales_with_zoom() -> void:
	# Yakınlaştırılmışken aynı parmak hareketi dünyada daha az yol demektir.
	assert_eq(CameraMath.pan(Vector2.ZERO, Vector2(20, 0), 2.0), Vector2(-10, 0))


func test_clamp_zoom() -> void:
	assert_eq(CameraMath.clamp_zoom(0.1, 0.5, 2.0), 0.5)
	assert_eq(CameraMath.clamp_zoom(3.0, 0.5, 2.0), 2.0)
	assert_eq(CameraMath.clamp_zoom(1.2, 0.5, 2.0), 1.2)


func test_zoom_at_keeps_point_under_cursor() -> void:
	var camera := Vector2(200, 100)
	var offset := Vector2(150, -50)
	var world_before := camera + offset / 1.0
	var new_camera := CameraMath.zoom_at(camera, offset, 1.0, 2.0)
	var world_after := new_camera + offset / 2.0
	assert_almost_eq(world_after.x, world_before.x, 0.001)
	assert_almost_eq(world_after.y, world_before.y, 0.001)


func test_zoom_at_center_does_not_move_camera() -> void:
	assert_eq(CameraMath.zoom_at(Vector2(5, 5), Vector2.ZERO, 1.0, 1.5), Vector2(5, 5))


func test_clamp_position() -> void:
	var bounds := Rect2(0, 0, 100, 50)
	assert_eq(CameraMath.clamp_position(Vector2(-10, 20), bounds), Vector2(0, 20))
	assert_eq(CameraMath.clamp_position(Vector2(150, 80), bounds), Vector2(100, 50))
	assert_eq(CameraMath.clamp_position(Vector2(30, 30), bounds), Vector2(30, 30))


func test_fit_zoom_uses_tighter_axis() -> void:
	# Genişlik sınırlayıcı: 1000 * 0.9 / 2000 = 0.45
	assert_almost_eq(
		CameraMath.fit_zoom(Vector2(2000, 500), Vector2(1000, 1000), 0.1), 0.45, 0.0001
	)
	# Yükseklik sınırlayıcı: 720 / 1440 = 0.5
	assert_almost_eq(CameraMath.fit_zoom(Vector2(100, 1440), Vector2(1280, 720), 0.0), 0.5, 0.0001)
