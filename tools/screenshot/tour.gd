extends SceneTree
## Geliştirici aracı: bütün pencerelerin ekran görüntüsünü sırayla alır (görsel kontrol için).
##   godot --path . --resolution 1600x900 -s tools/screenshot/tour.gd -- <klasör>
## Çıktılar: gun_sonu, magaza, personel, dunya, banka, oyun_sonu (.png). Oyun durumu araç içinde
## değiştirilir (para, gün, aşama); kayıt dosyasına dokunulmaz.

const MAIN_SCENE := "res://src/main/main.tscn"

var _main: Node
var _folder := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0] if args.size() > 0 else "user://"
	_run.call_deferred()


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.settings.tutorial_done = true
	game.new_game(9)
	game.intro_pending = false
	_main = load(MAIN_SCENE).instantiate()
	root.add_child(_main)
	await process_frame
	var session: GameSession = game.session
	session.choose(0)
	for offer in session.economy.offers.duplicate():
		session.economy.accept(offer.id)
	_ui("OffersDialog").hide()
	# Kart kod içinden seçildiği için penceresi kendiliğinden kapanmaz.
	_ui("StoryCard").hide()
	session.workers.assign(&"murat", &"cutting")
	session.workers.assign(&"fatma", &"sanding")
	session.workers.assign(&"emre", &"assembly")
	session.workers.assign(&"hasan_usta", &"painting")
	session.start_day()
	for i in 4:
		session.release_product(&"chair")
	var guard := 0
	while session.time.phase == TimeSystem.Phase.WORKDAY and guard < 2000:
		session.tick_minute()
		guard += 1
		if guard % 20 == 0:
			await process_frame
	await _shot("gun_sonu")
	_ui("DayEndScreen").hide()
	_ui("StoryCard").hide()
	# Büyümüş bir atölye: para, ileri gün, ikinci aşama.
	session.economy.adjust_money(200000)
	session.time.day = 12
	session.advance_stage()
	session.purchase_machine(&"assembly")
	session.purchase_machine(&"panel_saw")
	_ui("ShopDialog").open()
	await _shot("magaza")
	_ui("ShopDialog").hide()
	_ui("PeopleDialog").open()
	await _shot("personel")
	_ui("PeopleDialog").hide()
	_ui("WorldMapDialog").open()
	await _shot("dunya")
	_ui("WorldMapDialog").hide()
	session.take_loan(25000)
	_ui("BankDialog").open()
	await _shot("banka")
	_ui("BankDialog").hide()
	session.finish(&"gizli_son", session.last_report)
	await _shot("oyun_sonu")
	quit()


func _ui(node_name: String) -> Control:
	return _main.get_node("UI/" + node_name)


func _shot(file_name: String) -> void:
	for i in 40:
		await process_frame
	var path := _folder.path_join(file_name + ".png")
	root.get_texture().get_image().save_png(path)
	print("Kaydedildi: ", path)
