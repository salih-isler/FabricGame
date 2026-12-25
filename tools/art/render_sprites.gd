extends SceneTree
## Geliştirici aracı: oyunun görsellerini kodla kurulan 3B modellerden üretir (indirme yok).
## İzometrik kamera oyunun 2:1 ızgarasıyla birebir aynıdır; ışık, gölge ve yüzey dokusu gerçektir.
## Kullanım (pencereli, Vulkan ile):
##   godot --path . --rendering-method forward_plus -s tools/art/render_sprites.gd -- [ad süzgeci]
## Çıktı: assets/art/sprites/<ad>.png ve konum tablosu src/world/sprite_manifest.gd

const Kit := preload("res://tools/art/model_kit.gd")
const STATIONS := preload("res://tools/art/station_models.gd")
const PROPS := preload("res://tools/art/prop_models.gd")
const WORKER := preload("res://tools/art/worker_model.gd")
const TEXTURES := preload("res://tools/art/texture_maker.gd")
const OUT := "res://assets/art/sprites/"
const TILES_OUT := "res://assets/art/tiles/"
const MANIFEST := "res://src/world/sprite_manifest.gd"
const WORKER_FRAME := Vector2i(96, 160)
const WORKER_ANCHOR := Vector2(48, 136)
## Oyundaki 128 piksellik karo için iki kat çözünürlük.
const PIXEL_SCALE := 2.0
const PIXELS_PER_UNIT := 128.0 / sqrt(2.0) * PIXEL_SCALE
const SHADOW_STRENGTH := 0.42

var _view: SubViewport
var _camera: Camera3D
var _stage: Node3D
var _ground: MeshInstance3D
var _environment: Environment
var _filter := ""
## Ad → ızgara noktasından görselin sol üst köşesine uzaklık (oyun pikseli).
var _offsets := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_filter = args[0] if args.size() > 0 else ""
	_setup()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_offsets = (load(MANIFEST) as GDScript).OFFSETS.duplicate() if ResourceLoader.exists(MANIFEST) else {}
	for name in STATIONS.names():
		await _render("station_" + name, STATIONS.build.bind(name), Vector2i(560, 460))
	for name in PROPS.PRODUCTS:
		await _render("product_" + name, PROPS.product.bind(name), Vector2i(200, 200))
	for name in PROPS.PROPS:
		await _render("prop_" + name, PROPS.prop.bind(name), Vector2i(560, 600))
	for name in PROPS.SIDE_PROPS:
		await _render("prop_%s_side" % name, PROPS.side_prop.bind(name), Vector2i(560, 600))
	for kind in PROPS.WALLS:
		await _render("wall_left_" + kind, PROPS.wall.bind(kind, true), Vector2i(300, 600), false)
		await _render("wall_right_" + kind, PROPS.wall.bind(kind, false), Vector2i(300, 600), false)
	await _render("truck", PROPS.truck, Vector2i(1000, 1300))
	for variant in 4:
		await _render("tree_%d" % variant, PROPS.tree.bind(variant), Vector2i(300, 400))
	for cells in PROPS.HOUSES:
		for variant in 3:
			var name := "house_%dx%d_%d" % [cells.x, cells.y, variant]
			await _render(name, PROPS.house.bind(cells, variant), Vector2i(1000, 1000))
	await _render("store", PROPS.store, Vector2i(1700, 1500))
	await _render_worker()
	for name in TEXTURES.names():
		if _wanted("tile_" + name):
			TEXTURES.make(name).save_png(TILES_OUT + name + ".png")
	_write_manifest()
	quit()


func _wanted(name: String) -> bool:
	return _filter == "" or name.contains(_filter)


func _write_manifest() -> void:
	var lines: Array[String] = [
		"class_name SpriteManifest",
		"extends RefCounted",
		"## Üretilen görsellerin yerleşimi. Elle düzenlenmez: tools/art/render_sprites.gd yazar.",
		"## Ad → ızgara noktasından görselin sol üst köşesine uzaklık (oyun pikseli).",
		"",
		"const OFFSETS: Dictionary[String, Vector2] = {"
	]
	var names := _offsets.keys()
	names.sort()
	for name in names:
		lines.append("\t\"%s\": Vector2(%s, %s)," % [name, _offsets[name].x, _offsets[name].y])
	lines.append("}")
	var file := FileAccess.open(MANIFEST, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")


## Çalışan karesi iki satırdır: önden (sol-aşağı bakar) ve arkadan (sol-yukarı bakar).
func _render_worker() -> void:
	if not _wanted("worker"):
		return
	var sheet_size := Vector2i(WORKER_FRAME.x * WORKER.FRAMES, WORKER_FRAME.y * 2)
	var sheet := Image.create(sheet_size.x, sheet_size.y, false, Image.FORMAT_RGBA8)
	var masks := Image.create(sheet_size.x, sheet_size.y, false, Image.FORMAT_RGBA8)
	_aim(WORKER_FRAME, WORKER_ANCHOR)
	for row in 2:
		for frame in WORKER.FRAMES:
			var at := Vector2i(frame * WORKER_FRAME.x, row * WORKER_FRAME.y)
			_clear_stage()
			WORKER.build(_stage, frame, row == 1, false)
			sheet.blit_rect(await _shoot_with_shadow(false), Rect2i(Vector2i.ZERO, WORKER_FRAME), at)
			_clear_stage()
			WORKER.build(_stage, frame, row == 1, true)
			_environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			_environment.ssao_enabled = false
			masks.blit_rect(await _shoot(), Rect2i(Vector2i.ZERO, WORKER_FRAME), at)
			_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			_environment.ssao_enabled = true
	sheet.save_png(OUT + "worker.png")
	masks.save_png(OUT + "worker_mask.png")
	_offsets["worker"] = -WORKER_ANCHOR / PIXEL_SCALE


func _setup() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_8X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	_environment = Environment.new()
	var environment := _environment
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0, 0, 0, 0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.87, 1.0)
	environment.ambient_light_energy = 0.55
	environment.ssao_enabled = true
	environment.ssao_radius = 0.12
	environment.ssao_intensity = 3.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 1.6
	var holder := WorldEnvironment.new()
	holder.environment = environment
	_view.add_child(holder)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.far = 60.0
	_view.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	_view.add_child(sun)
	sun.look_at_from_position(Vector3(-1.5, 4.6, 2.3), Vector3.ZERO)
	_stage = Node3D.new()
	_view.add_child(_stage)
	_ground = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	_ground.mesh = plane
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.7, 0.7, 0.7)
	white.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_ground.material_override = white
	_ground.visible = false
	_view.add_child(_ground)


## Modeli çeker: nesnenin kendisi + yere düşen gölgesi. Model orijini görselin ortasında,
## alttan üçte birdedir; kırpma payı konum tablosuna yazılır.
func _render(name: String, builder: Callable, size: Vector2i, with_shadow := true) -> void:
	if not _wanted(name):
		return
	_clear_stage()
	builder.call(_stage)
	var anchor := Vector2(size.x / 2.0, size.y * 0.68)
	_aim(size, anchor)
	var image := await _shoot_with_shadow(with_shadow)
	var used := image.get_used_rect()
	if used.position.x <= 0 or used.position.y <= 0 or used.end.x >= size.x or used.end.y >= size.y:
		push_warning("%s tuvale sığmadı: %s / %s" % [name, used, size])
	# Kenarda saydam pay: tekrar eden doku kipinde karşı kenarın rengi sızmasın.
	used = used.grow(4).intersection(Rect2i(Vector2i.ZERO, size))
	image = image.get_region(used)
	image.save_png(OUT + name + ".png")
	_offsets[name] = (Vector2(used.position) - anchor) / PIXEL_SCALE


func _clear_stage() -> void:
	for child in _stage.get_children():
		child.free()


func _shoot_with_shadow(with_shadow: bool) -> Image:
	var body := await _shoot()
	if not with_shadow:
		body.convert(Image.FORMAT_RGBA8)
		return body
	_ground.visible = true
	_set_shadows_only(true)
	var shade := await _shoot()
	_ground.visible = false
	return _with_shadow(body, shade)


func _aim(size: Vector2i, anchor: Vector2) -> void:
	_view.size = size
	_camera.size = size.y / PIXELS_PER_UNIT
	_camera.rotation_degrees = Vector3(-30, 45, 0)
	var basis := _camera.basis
	var offset := (Vector2(size) / 2.0 - anchor) / PIXELS_PER_UNIT
	_camera.position = basis.z * 25.0 + basis.x * offset.x - basis.y * offset.y


func _shoot() -> Image:
	for i in 3:
		await process_frame
	return _view.get_texture().get_image()


func _set_shadows_only(value: bool) -> void:
	var mode := (
		GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if value
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	)
	for node in _stage.find_children("*", "GeometryInstance3D", true, false):
		node.cast_shadow = mode


## Gölge: aydınlık zemine göre kararma oranı saydam siyaha çevrilir, nesne üstüne konur.
func _with_shadow(body: Image, shade: Image) -> Image:
	var lit := shade.get_pixel(0, shade.get_height() - 1).get_luminance()
	var result := Image.create(body.get_width(), body.get_height(), false, Image.FORMAT_RGBA8)
	for y in body.get_height():
		for x in body.get_width():
			var top := body.get_pixel(x, y)
			var dark := clampf(1.0 - shade.get_pixel(x, y).get_luminance() / lit, 0.0, 1.0)
			var under := 0.0 if dark < 0.1 else (dark - 0.1) * 1.2 * SHADOW_STRENGTH / 0.6
			under = minf(under, SHADOW_STRENGTH)
			var alpha := top.a + under * (1.0 - top.a)
			if alpha <= 0.004:
				continue
			# Görüntü önceden çarpılmış değildir; rengi alfaya göre karıştır.
			var mix := top.a / alpha
			result.set_pixel(x, y, Color(top.r * mix, top.g * mix, top.b * mix, alpha))
	return result
