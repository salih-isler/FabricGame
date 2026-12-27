class_name UiKit
extends RefCounted
## Kodla kurulan satırların ortak parçaları: yazı, ikon, ikonlu bilgi ve düğme.

const ICON_FOLDER := "res://assets/art/ui/icons/"


static func icon_texture(icon_name: String) -> Texture2D:
	return load(ICON_FOLDER + icon_name + ".svg")


static func icon(icon_name: String, side: float, color := UiPalette.INK) -> TextureRect:
	var image := TextureRect.new()
	image.texture = icon_texture(icon_name)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2(side, side)
	image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.modulate = color
	return image


## variation: temadaki yazı türü (TitleLabel, HeadLabel, StrongLabel, FigureLabel, NoteLabel).
static func label(text: String, variation := &"", color := Color.TRANSPARENT) -> Label:
	var result := Label.new()
	result.text = text
	result.theme_type_variation = variation
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if color.a > 0.0:
		result.add_theme_color_override("font_color", color)
	return result


## Birden çok satıra bölünebilen yazı.
static func paragraph(text: String, variation := &"", color := Color.TRANSPARENT) -> Label:
	var result := label(text, variation, color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return result


## İkon ve yanında kısa bilgi: "takvim 15. gün" gibi.
static func fact(icon_name: String, text: String, color := UiPalette.MUTED) -> HBoxContainer:
	var line := row(5)
	line.add_child(icon(icon_name, 17, color))
	line.add_child(label(text, &"NoteLabel", color))
	return line


static func row(separation := 10) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func column(separation := 4) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


static func panel(variation: StringName) -> PanelContainer:
	var result := PanelContainer.new()
	result.theme_type_variation = variation
	return result


static func button(
	text: String, icon_name := "", variation := &"", min_size := Vector2(0, 48)
) -> Button:
	var result := Button.new()
	result.text = text
	result.theme_type_variation = variation
	result.custom_minimum_size = min_size
	if icon_name != "":
		result.icon = icon_texture(icon_name)
	return result


## Kutusuna yayılan geniş düğme: ikon yazının yanında durur.
static func wide_button(
	text: String, icon_name: String, variation := &"", min_size := Vector2(0, 50)
) -> IconButton:
	var result := IconButton.new()
	result.text = text
	result.theme_type_variation = variation
	result.custom_minimum_size = min_size
	result.glyph = icon_texture(icon_name)
	return result


static func clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## Kaydırma alanı içeriği kadar büyür, en çok max_height olur. Bir kez çağrılır.
static func fit_scroll(scroll: ScrollContainer, content: Control, max_height: float) -> void:
	var fit := func() -> void:
		scroll.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, max_height)
	content.minimum_size_changed.connect(fit)
	fit.call()
