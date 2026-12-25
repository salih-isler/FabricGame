class_name IntroScreen
extends Control
## Yeni oyunun başındaki mektup: ekran kararır, babanın mektubu sağdan hafifçe dönerek kayar ve
## metin daktilo gibi yazılır. Dokunmak ya da "Devam" önce yazıyı tamamlar, sonra sayfayı çevirir
## (kağıt sola kayıp gider, yenisi gelir). Son sayfada "Atölyeye gir" ekranı kapatır.
## "Atla" her an mektubu kapatır. Metinler data/config/intro.json dosyasındadır.

signal finished

const DIM_ALPHA := 0.78
const FADE_SECONDS := 0.5
const SLIDE_SECONDS := 0.55
const SLIDE_DISTANCE := 520.0
## Saniyede yazılan harf.
const TYPE_SPEED := 45.0
const START_ROTATION := 6.0
const REST_ROTATION := -1.5

var page := 0
var _pages: Array[String] = []
var _type_tween: Tween
var _busy := false
var _rest_position := Vector2.ZERO

@onready var _dim: ColorRect = %Dim
@onready var _letter: PanelContainer = %Letter
@onready var _greeting: Label = %Greeting
@onready var _body: Label = %Body
@onready var _signature: Label = %Signature
@onready var _page_label: Label = %PageLabel
@onready var _next_button: Button = %NextButton
@onready var _skip_button: Button = %SkipButton


func _ready() -> void:
	hide()
	_next_button.pressed.connect(advance)
	_skip_button.pressed.connect(finish)


## Mektubu baştan oynatır.
func play(greeting: String, pages: Array[String], signature: String) -> void:
	_pages = pages
	page = 0
	_greeting.text = greeting
	_signature.text = signature
	show()
	modulate.a = 1.0
	_dim.color.a = 0.0
	create_tween().tween_property(_dim, "color:a", DIM_ALPHA, FADE_SECONDS)
	await get_tree().process_frame
	_rest_position = _letter.position
	_show_page(true)


func is_playing() -> bool:
	return visible


## Yazı sürüyorsa tamamlar; bittiyse sonraki sayfaya geçer; son sayfadaysa kapatır.
func advance() -> void:
	if _busy:
		return
	if _type_tween != null and _type_tween.is_running():
		_type_tween.kill()
		_body.visible_ratio = 1.0
		_on_typed()
		return
	if page >= _pages.size() - 1:
		finish()
		return
	page += 1
	_turn_page()


func finish() -> void:
	if not visible:
		return
	if _type_tween != null:
		_type_tween.kill()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(hide)
	tween.tween_callback(func() -> void: modulate.a = 1.0)
	finished.emit()


func _gui_input(event: InputEvent) -> void:
	var tapped: bool = (
		(event is InputEventMouseButton and event.pressed)
		or (event is InputEventScreenTouch and event.pressed)
	)
	if tapped:
		accept_event()
		advance()


func _show_page(first: bool) -> void:
	var last := page == _pages.size() - 1
	_body.text = _pages[page]
	_body.visible_ratio = 0.0
	_signature.visible = false
	_page_label.text = "%d / %d" % [page + 1, _pages.size()]
	_next_button.text = "Atölyeye gir" if last else "Devam"
	_next_button.disabled = true
	_busy = true
	_letter.pivot_offset = _letter.size / 2.0
	_letter.position = _rest_position + Vector2(SLIDE_DISTANCE, 40)
	_letter.rotation_degrees = START_ROTATION
	_letter.modulate.a = 0.0
	var delay := FADE_SECONDS * 0.6 if first else 0.0
	var tween := create_tween().set_parallel()
	(
		tween
		. tween_property(_letter, "position", _rest_position, SLIDE_SECONDS)
		. set_delay(delay)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)
	(
		tween
		. tween_property(_letter, "rotation_degrees", REST_ROTATION, SLIDE_SECONDS)
		. set_delay(delay)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	tween.tween_property(_letter, "modulate:a", 1.0, SLIDE_SECONDS * 0.6).set_delay(delay)
	tween.chain().tween_callback(_start_typing)
	if Game.audio != null:
		Game.audio.play("card", -4.0)


func _start_typing() -> void:
	_busy = false
	_next_button.disabled = false
	var seconds := maxf(0.3, _body.text.length() / TYPE_SPEED)
	_type_tween = create_tween()
	_type_tween.tween_property(_body, "visible_ratio", 1.0, seconds)
	_type_tween.tween_callback(_on_typed)


func _on_typed() -> void:
	_signature.visible = page == _pages.size() - 1


## Kağıt sola kayıp kaybolur, yeni sayfa sağdan gelir.
func _turn_page() -> void:
	_busy = true
	_next_button.disabled = true
	var tween := create_tween().set_parallel()
	(
		tween
		. tween_property(_letter, "position:x", _rest_position.x - SLIDE_DISTANCE * 0.6, 0.3)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_IN)
	)
	tween.tween_property(_letter, "rotation_degrees", REST_ROTATION - 8.0, 0.3)
	tween.tween_property(_letter, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(_show_page.bind(false))
