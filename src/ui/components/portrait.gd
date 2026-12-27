class_name Portrait
extends Control
## Vesikalık: konuşan kişinin atölyedeki yüzü, beyaz çerçeveli fotoğraf kağıdında. Kişi olmayan
## konuşanlarda (ör. defter) yerine ikon durur.

const FRAME := 7.0
const OBJECT_ICONS: Dictionary[String, String] = {"Babanın defteri": "notebook"}
const OLD_WORDS: Array[String] = ["Usta", "Amca"]
const OLD_HAIR := Color("b9bdc0")
const HAIR_COLORS: Array[Color] = [Color("2a1d16"), Color("4a3122"), Color("6b4a2f")]

var _backdrop := UiPalette.PEOPLE
var _face := WorkerFace.new()
var _icon := UiKit.icon("notebook", 72)


func _init() -> void:
	# Sahnede boyut verildiyse o kalır.
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(72, 72)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	add_child(_icon)
	_icon.hide()
	resized.connect(_layout)


## Atölyede tanınan biri: kendi yüzüyle.
func set_worker(definition: WorkerDef) -> void:
	_icon.hide()
	_face.show()
	_face.set_worker(definition)
	_backdrop = UiPalette.PEOPLE
	queue_redraw()


## Dışarıdan gelen biri: gömleği kartın rengindedir.
func set_speaker(speaker: String, color: Color) -> void:
	_backdrop = color.lerp(UiPalette.PAPER, 0.6)
	_icon.visible = OBJECT_ICONS.has(speaker)
	_face.visible = not _icon.visible
	if _icon.visible:
		_icon.texture = UiKit.icon_texture(OBJECT_ICONS[speaker])
	else:
		var person := WorkerDef.new()
		var is_old := OLD_WORDS.any(func(word: String) -> bool: return word in speaker)
		var hair := HAIR_COLORS[absi(speaker.hash()) % HAIR_COLORS.size()]
		person.shirt_color = color
		person.hair_color = OLD_HAIR if is_old else hair
		person.skin_color = Color(0.85, 0.65, 0.5)
		_face.set_worker(person)
	queue_redraw()


func _layout() -> void:
	var inner := size - Vector2(FRAME, FRAME) * 2.0
	var side := minf(inner.x, inner.y)
	_face.size = Vector2(side, side)
	_face.position = Vector2((size.x - side) / 2.0, size.y - FRAME - side)
	_icon.size = Vector2(side, side) * 0.6
	_icon.position = (size - _icon.size) / 2.0


func _draw() -> void:
	var paper := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(paper.position + Vector2(0, 3), paper.size), Color(UiPalette.INK, 0.25))
	draw_rect(paper, UiPalette.SLIP)
	draw_rect(paper.grow(-FRAME), _backdrop)
