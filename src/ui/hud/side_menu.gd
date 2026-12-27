class_name SideMenu
extends Control
## Sağ kenardaki menü çubuğu: Siparişler, Üretim ve Çalışanlar panelleri çekmece olarak açılır.
## Aynı anda tek çekmece açıktır; açık sekmenin düğmesine tekrar basınca kapanır. Paneller sahnede
## yerlerinde (UI altında) kalır, yalnız konumlarını ve görünürlüklerini bu menü yönetir.

signal tab_changed(key: String)

const TAB_WIDTH := 100.0
const TAB_HEIGHT := 84.0
const DRAWER_WIDTH := 360.0
const TOP_MARGIN := 100.0
const EDGE_MARGIN := 12.0
const SLIDE_DISTANCE := 40.0
const SLIDE_SECONDS := 0.18
const ICONS: Dictionary[String, String] = {
	"orders": "orders",
	"production": "production",
	"roster": "roster",
}

var current := ""
var _panels: Dictionary[String, Control] = {}
var _buttons: Dictionary[String, Button] = {}

@onready var _tabs: VBoxContainer = %Tabs


## panels: sekme anahtarı → panel; titles: sekme anahtarı → düğme yazısı (aynı sırayla).
func setup(panels: Dictionary[String, Control], titles: Dictionary[String, String]) -> void:
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	_panels = panels
	_buttons.clear()
	for key in titles:
		var button := Button.new()
		button.name = key.to_pascal_case() + "Tab"
		button.text = titles[key]
		button.theme_type_variation = &"SideTab"
		button.icon = UiKit.icon_texture(ICONS.get(key, "orders"))
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(TAB_WIDTH, TAB_HEIGHT)
		button.add_theme_font_size_override("font_size", 16)
		button.pressed.connect(toggle.bind(key))
		_tabs.add_child(button)
		_buttons[key] = button
	for key in _panels:
		_place(_panels[key])
		_panels[key].hide()
	current = ""


func toggle(key: String) -> void:
	if current == key:
		close()
	else:
		open(key)


func open(key: String) -> void:
	if not _panels.has(key) or current == key:
		_sync_buttons()
		return
	if current != "":
		_panels[current].hide()
	current = key
	var panel := _panels[key]
	_place(panel)
	panel.show()
	panel.modulate.a = 0.0
	panel.position.x += SLIDE_DISTANCE
	var target_x := panel.position.x - SLIDE_DISTANCE
	var tween := panel.create_tween().set_parallel()
	tween.tween_property(panel, "modulate:a", 1.0, SLIDE_SECONDS)
	(
		tween
		. tween_property(panel, "position:x", target_x, SLIDE_SECONDS)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)
	_sync_buttons()
	tab_changed.emit(key)


func close() -> void:
	if current != "":
		_panels[current].hide()
	current = ""
	_sync_buttons()
	tab_changed.emit("")


func is_open(key: String) -> bool:
	return current == key


func tab_button(key: String) -> Button:
	return _buttons.get(key)


## Sekmenin köşesinde bekleyen iş sayısı; sıfırsa görünmez.
func set_badge(key: String, count: int) -> void:
	var button := tab_button(key)
	var badge := button.get_node_or_null("Badge") as Label
	if badge == null:
		badge = UiKit.label("", &"StrongLabel", Color.WHITE)
		badge.name = "Badge"
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var box := StyleBoxFlat.new()
		box.bg_color = UiPalette.BAD
		box.set_corner_radius_all(3)
		box.content_margin_left = 7.0
		box.content_margin_right = 7.0
		badge.add_theme_stylebox_override("normal", box)
		badge.position = Vector2(6, 6)
		button.add_child(badge)
	badge.text = str(count)
	badge.visible = count > 0


## Panel çekmece alanını doldurur: sekme çubuğunun solunda, üst çubuğun altında.
func _place(panel: Control) -> void:
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -(TAB_WIDTH + DRAWER_WIDTH)
	panel.offset_right = -TAB_WIDTH
	panel.offset_top = TOP_MARGIN
	panel.offset_bottom = -EDGE_MARGIN


func _sync_buttons() -> void:
	for key in _buttons:
		_buttons[key].set_pressed_no_signal(key == current)
