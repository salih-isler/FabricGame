extends SceneTree
## Geliştirici aracı: ana sahneyi açar, ilk günü biraz oynatır ve ekran görüntüsü kaydeder.
## Kullanım (pencereli, başsız değil):
##   godot --path . -s tools/screenshot/capture.gd -- <çıktı.png> [dakika] [kip]
## kip: "kart" (ilk sabahın hikaye kartı), "ogretici" (öğretici ilk adımı), "ayarlar"
## (ayarlar penceresi), "cekmece" (Çalışanlar çekmecesi açık), "mektup" (açılış mektubu);
## verilmezse gün oynatılıp atölye çekilir.
## Görsel değişiklikleri gözle kontrol etmek içindir; testlerin yerini tutmaz.

const MAIN_SCENE := "res://src/main/main.tscn"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path := args[0] if args.size() > 0 else "user://capture.png"
	var minutes := int(args[1]) if args.size() > 1 else 150
	var mode := args[2] if args.size() > 2 else ""
	_run.call_deferred(out_path, minutes, mode)


func _run(out_path: String, minutes: int, mode: String) -> void:
	var game: Node = root.get_node("Game")
	game.settings.tutorial_done = mode != "ogretici"
	game.new_game(7)
	game.intro_pending = mode == "mektup"
	var main: Node = load(MAIN_SCENE).instantiate()
	root.add_child(main)
	await process_frame
	var session: GameSession = game.session
	if mode == "mektup":
		# Mektup kayıp gelsin ve ilk sayfa yazılsın.
		for i in 200:
			await process_frame
		await _save(out_path)
		return
	if mode in ["kart", "ogretici", "ayarlar"]:
		# Öğretici, oyuncunun gördüğü gibi (kart ve teklifler açık) çekilir.
		if mode != "ogretici":
			main.get_node("UI/OffersDialog").hide()
		if mode == "ayarlar":
			main.get_node("UI/StoryCard").hide()
			main.get_node("UI/SettingsDialog").open()
		await _save(out_path)
		return
	session.choose(0)
	for offer in session.economy.offers.duplicate():
		session.economy.accept(offer.id)
	session.workers.assign(&"murat", &"cutting")
	session.workers.assign(&"fatma", &"sanding")
	session.workers.assign(&"emre", &"assembly")
	session.workers.assign(&"hasan_usta", &"painting")
	# İşçiler tezgahlarına yürüsün (yürüyüş gerçek zamanlıdır).
	for i in 180:
		await process_frame
	session.start_day()
	for i in 5:
		session.release_product(&"chair" if i % 2 == 0 else &"table")
	for i in minutes:
		session.tick_minute()
		if i % 4 == 0:
			await process_frame
	for dialog in ["UI/OffersDialog", "UI/StoryCard"]:
		if main.has_node(dialog):
			main.get_node(dialog).hide()
	# "cekmece": bir işçi seçili, Çalışanlar çekmecesi açık.
	if mode == "cekmece":
		main.get_node("SelectionController").select(&"emre")
	# "kamyon": kamyon rampaya yanaşsın diye beklenir (dakika 580 civarı verilmeli).
	if mode == "kamyon":
		for i in 240:
			await process_frame
	await _save(out_path)


func _save(out_path: String) -> void:
	for i in 30:
		await process_frame
	var image := root.get_texture().get_image()
	image.save_png(out_path)
	print("Kaydedildi: ", out_path)
	quit()
