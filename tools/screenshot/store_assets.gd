extends SceneTree
## Geliştirici aracı: mağaza görsellerini üretir.
##   godot --headless --path . -s tools/screenshot/store_assets.gd -- <klasör> <ekran.png>
## Çıktılar: <klasör>/icon_512.png (icon.svg'den) ve <klasör>/feature_graphic_1024x500.png
## (verilen ekran görüntüsünün ortasından kırpılır).

const ICON_SIZE := 512
const FEATURE_SIZE := Vector2i(1024, 500)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Kullanım: -- <klasör> <ekran.png>")
		quit(1)
		return
	var folder := args[0]
	var svg := FileAccess.get_file_as_string("res://icon.svg")
	var icon := Image.new()
	icon.load_svg_from_string(svg, ICON_SIZE / 128.0)
	icon.save_png(folder.path_join("icon_512.png"))
	var shot := Image.load_from_file(args[1])
	var ratio := float(FEATURE_SIZE.x) / FEATURE_SIZE.y
	var crop_height := int(shot.get_width() / ratio)
	var top := (shot.get_height() - crop_height) / 2
	var feature := shot.get_region(Rect2i(0, top, shot.get_width(), crop_height))
	feature.resize(FEATURE_SIZE.x, FEATURE_SIZE.y, Image.INTERPOLATE_LANCZOS)
	feature.save_png(folder.path_join("feature_graphic_1024x500.png"))
	print("Mağaza görselleri: ", folder)
	quit()
