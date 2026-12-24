class_name ProductionPanel
extends MarginContainer
## Sol alttaki üretim paneli: her ürün için "üretime al" düğmesi ve üretimdeki/biten sayısı.
## Görev 1.7'de siparişlerle birlikte genişleyecek.

const BUTTON_MIN_SIZE := Vector2(128, 60)
const BUTTON_FONT_SIZE := 16

var _session: GameSession
var _product_buttons: Dictionary[StringName, Button] = {}

@onready var _buttons: HFlowContainer = %ProductButtons
@onready var _in_progress_value: Label = %InProgressValue
@onready var _finished_value: Label = %FinishedValue
@onready var _rejected_value: Label = %RejectedValue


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
	button.text = "%s +\n%s" % [product.display_name, UiFormat.money(product.material_cost)]
	button.tooltip_text = "Malzeme bedeli ödenir, ürün üretime girer."
	button.custom_minimum_size = BUTTON_MIN_SIZE
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.pressed.connect(_on_product_button_pressed.bind(product.id))
	button.pressed.connect(UiAnim.bounce.bind(button))
	return button


func _refresh() -> void:
	_in_progress_value.text = str(_session.production.jobs_in_progress())
	_finished_value.text = str(_session.production.finished.size())
	_rejected_value.text = str(_session.production.rejected.size())
	for product_id in _product_buttons:
		_product_buttons[product_id].disabled = not _session.can_release(product_id)


func _on_product_button_pressed(product_id: StringName) -> void:
	_session.release_product(product_id)
