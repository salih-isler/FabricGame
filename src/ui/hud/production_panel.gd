class_name ProductionPanel
extends MarginContainer
## Üretim çekmecesi: üretilebilen her ürün için resimli "üretime al" düğmesi; üstte üretimdeki,
## stoktaki ve hatalı ürün sayıları.

const BUTTON_SIZE := Vector2(101, 134)
const PICTURE_SIZE := Vector2(80, 54)
const MAX_LIST_HEIGHT := 420.0
const DISABLED_ALPHA := 0.4

var _session: GameSession
var _product_buttons: Dictionary[StringName, Button] = {}

@onready var _buttons: HFlowContainer = %ProductButtons
@onready var _in_progress_value: Label = %InProgressValue
@onready var _finished_value: Label = %FinishedValue
@onready var _rejected_value: Label = %RejectedValue


func _ready() -> void:
	UiKit.fit_scroll(%Scroll, _buttons, MAX_LIST_HEIGHT)


func bind(session: GameSession) -> void:
	_session = session
	session.production.station_added.connect(_rebuild_buttons.unbind(1))
	_rebuild_buttons()
	_connect_counters()


## Üretilebilen her ürün için bir düğme (yeni makine alınınca yeni ürünler eklenir).
func _rebuild_buttons() -> void:
	var session := _session
	_product_buttons.clear()
	for child in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()
	for product_id in IdSort.sorted(session.data.products.keys()):
		if session.production.can_produce(product_id):
			var button := _make_button(session.data.products[product_id])
			_buttons.add_child(button)
			_product_buttons[product_id] = button
	_refresh()


func _connect_counters() -> void:
	var session := _session
	var production := session.production
	production.job_queued.connect(_refresh.unbind(2))
	production.job_finished.connect(_refresh.unbind(2))
	production.job_rejected.connect(_refresh.unbind(2))
	production.stock_changed.connect(_refresh)
	session.economy.money_changed.connect(_refresh.unbind(1))
	_refresh()


func _make_button(product: ProductDef) -> Button:
	var button := Button.new()
	button.name = String(product.id).to_pascal_case() + "Button"
	button.theme_type_variation = &"ChoiceButton"
	button.tooltip_text = "Malzeme bedeli ödenir, ürün üretime girer."
	button.custom_minimum_size = BUTTON_SIZE
	var content := UiKit.column(0)
	content.name = "Content"
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(content)
	content.add_child(SpritePicture.of_product(product.id, PICTURE_SIZE))
	var title := UiKit.label(product.display_name, &"StrongLabel")
	title.add_theme_font_size_override("font_size", 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.add_theme_constant_override("line_spacing", -4)
	content.add_child(title)
	var cost := UiKit.label(UiFormat.money(product.material_cost), &"NoteLabel")
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(cost)
	button.pressed.connect(_on_product_button_pressed.bind(product.id))
	button.pressed.connect(UiAnim.bounce.bind(button))
	return button


func _refresh() -> void:
	_in_progress_value.text = str(_session.production.jobs_in_progress())
	_finished_value.text = str(_session.production.finished.size())
	_rejected_value.text = str(_session.production.rejected.size())
	for product_id in _product_buttons:
		var button := _product_buttons[product_id]
		button.disabled = not _session.can_release(product_id)
		button.get_node("Content").modulate.a = DISABLED_ALPHA if button.disabled else 1.0


func _on_product_button_pressed(product_id: StringName) -> void:
	_session.release_product(product_id)
