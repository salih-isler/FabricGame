class_name ProductionPanel
extends MarginContainer
## Sol alttaki üretim paneli: her ürün için "üretime al" düğmesi ve üretimdeki/biten sayısı.
## Görev 1.7'de siparişlerle birlikte genişleyecek.

const BUTTON_MIN_SIZE := Vector2(150, 52)
const BUTTON_FONT_SIZE := 20

var _session: GameSession

@onready var _buttons: HBoxContainer = %ProductButtons
@onready var _in_progress_value: Label = %InProgressValue
@onready var _finished_value: Label = %FinishedValue
@onready var _rejected_value: Label = %RejectedValue


func bind(session: GameSession) -> void:
	_session = session
	for child in _buttons.get_children():
		child.queue_free()
	var product_ids := session.data.products.keys()
	product_ids.sort()
	for product_id: StringName in product_ids:
		if session.production.can_produce(product_id):
			_buttons.add_child(_make_button(session.data.products[product_id]))
	var production := session.production
	production.job_queued.connect(_refresh.unbind(2))
	production.job_finished.connect(_refresh.unbind(2))
	production.job_rejected.connect(_refresh.unbind(2))
	_refresh()


func _make_button(product: ProductDef) -> Button:
	var button := Button.new()
	button.name = String(product.id).to_pascal_case() + "Button"
	button.text = "%s +" % product.display_name
	button.custom_minimum_size = BUTTON_MIN_SIZE
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.pressed.connect(_on_product_button_pressed.bind(product.id))
	return button


func _refresh() -> void:
	_in_progress_value.text = str(_session.production.jobs_in_progress())
	_finished_value.text = str(_session.production.finished.size())
	_rejected_value.text = str(_session.production.rejected.size())


func _on_product_button_pressed(product_id: StringName) -> void:
	_session.production.release(product_id)
