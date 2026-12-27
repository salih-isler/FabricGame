class_name StationPanel
extends MarginContainer
## Dokunulan tezgahın penceresi: durumu, varsayılan özellikleri ve atama kutuları.
## Boş kutu soluk gridir ve ortasında artı vardır. Hesap yapmaz, yalnız gösterir ve sinyal yayar.

signal slot_pressed(station_id: StringName, slot: int)
signal move_requested
signal close_requested

const SLOT_SIZE := Vector2(104, 112)
const EMPTY_COLOR := Color(0.35, 0.4, 0.44, 0.16)
const EMPTY_BORDER := Color(0.35, 0.4, 0.44, 0.35)
const PLUS_COLOR := Color(0.35, 0.4, 0.44, 0.7)
const FILLED_COLOR := UiPalette.SLIP
const FILLED_BORDER := UiPalette.RULE
const FONT_SIZE := 16
const STATUS_SECONDS := 0.25
## Özellikler bundan uzunsa kendi içinde kayar; atama kutuları hep ekranda kalır.
const MAX_FEATURES_HEIGHT := 190.0

var station_id: StringName = &""
var _session: GameSession
var _status_wait := 0.0

@onready var _title: Label = %Title
@onready var _status: Label = %Status
@onready var _progress: ProgressBar = %Progress
@onready var _queue: Label = %Queue
@onready var _picture: SpritePicture = %Picture
@onready var _features: GridContainer = %Features
@onready var _features_scroll: ScrollContainer = %FeaturesScroll
@onready var _slots_title: Label = %SlotsTitle
@onready var _slots: HBoxContainer = %Slots


func _ready() -> void:
	%CloseButton.pressed.connect(func() -> void: close_requested.emit())
	%MoveButton.pressed.connect(func() -> void: move_requested.emit())


func bind(session: GameSession) -> void:
	_session = session
	session.workers.assignment_changed.connect(_refresh_slots.unbind(3))
	session.workers.worker_removed.connect(_refresh_slots.unbind(1))
	session.facility.machine_placed.connect(_refresh_features.unbind(1))


func show_station(p_station_id: StringName) -> void:
	station_id = p_station_id
	_title.text = _definition().display_name
	_picture.show_machine(_definition().visual)
	_refresh_features()
	_refresh_slots()
	_refresh_status()


func slot_button(slot: int) -> Button:
	return _slots.get_node_or_null("Slot%d" % slot) as Button


func _process(delta: float) -> void:
	if not is_visible_in_tree() or station_id == &"":
		return
	_status_wait -= delta
	if _status_wait <= 0.0:
		_status_wait = STATUS_SECONDS
		_refresh_status()


func _definition() -> StationDef:
	return _session.data.stations[_session.facility.type_of(station_id)]


func _refresh_status() -> void:
	var state := _session.production.stations[station_id]
	_status.text = _state_text(state)
	var stopped := state.is_broken() or state.blocked
	_status.add_theme_color_override("font_color", UiPalette.BAD if stopped else UiPalette.INK)
	_progress.value = state.progress_ratio() * 100.0 if state.is_busy() else 0.0
	_queue.text = "Sırada %d · Çıkışta %d" % [state.queue.size(), state.outbox.size()]


func _state_text(state: StationState) -> String:
	if state.is_broken():
		return "Arızalı: %d dk" % state.downtime_left
	if state.blocked:
		return "Çıkış dolu, bekliyor"
	if _session.workers.crew(station_id).is_empty():
		return "Çalışan yok"
	if not state.is_busy():
		return "Boşta, iş bekliyor"
	var job := (
		"%s %%%d" % [state.current.product.display_name, roundi(state.progress_ratio() * 100)]
	)
	if _session.workers.present_crew(station_id).is_empty():
		return "Çalışan başında değil: " + job
	return "Çalışıyor: " + job


func _refresh_features() -> void:
	if station_id == &"":
		return
	for child in _features.get_children():
		_features.remove_child(child)
		child.queue_free()
	var definition := _definition()
	_add_feature("%s hızı" % definition.display_name, "%%%d" % roundi(definition.speed * 100))
	_add_feature("Kapasite", "%d çalışan" % definition.worker_slots)
	_add_feature("İşleme süresi", "\n".join(_product_times(definition)))
	_add_feature("Olası hatalar", "\n".join(definition.defects))
	_features_scroll.custom_minimum_size.y = minf(
		_features.get_combined_minimum_size().y, MAX_FEATURES_HEIGHT
	)


## Bu tezgahtan geçen ürünler ve süreleri; atölyede üretilebilenler varsa yalnız onlar.
func _product_times(definition: StationDef) -> Array[String]:
	var ready: Array[String] = []
	var all: Array[String] = []
	for product_id in IdSort.sorted(_session.data.products.keys()):
		var product := _session.data.products[product_id]
		for step in product.steps:
			if step.station_id != definition.id:
				continue
			var line := "%s: %d dk" % [product.display_name, ceili(step.minutes / definition.speed)]
			all.append(line)
			if _session.production.can_produce(product_id):
				ready.append(line)
	return ready if not ready.is_empty() else all


func _add_feature(label_text: String, value_text: String) -> void:
	var label := Label.new()
	label.text = label_text
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	label.add_theme_color_override("font_color", UiPalette.MUTED)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	_features.add_child(label)
	var value := Label.new()
	value.text = value_text
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.add_theme_font_size_override("font_size", FONT_SIZE)
	_features.add_child(value)


func _refresh_slots() -> void:
	if station_id == &"":
		return
	for child in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()
	var count := _session.workers.slot_count(station_id)
	_slots_title.text = "Çalışanlar (%d/%d)" % [_session.workers.crew(station_id).size(), count]
	for slot in count:
		_slots.add_child(_make_slot(slot, _session.workers.worker_in_slot(station_id, slot)))


func _make_slot(slot: int, worker: WorkerState) -> Button:
	var button := Button.new()
	button.name = "Slot%d" % slot
	button.custom_minimum_size = SLOT_SIZE
	button.pressed.connect(func() -> void: slot_pressed.emit(station_id, slot))
	var empty := worker == null
	var box := _slot_style(empty)
	var lit := box.duplicate() as StyleBoxFlat
	lit.bg_color = Color(box.bg_color.lightened(0.12), minf(box.bg_color.a + 0.12, 1.0))
	for state: String in ["normal", "focus"]:
		button.add_theme_stylebox_override(state, box)
	for state: String in ["hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, lit)
	if empty:
		button.text = "+"
		button.tooltip_text = "Çalışan ata"
		button.add_theme_font_size_override("font_size", 46)
		for color: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(color, PLUS_COLOR)
		return button
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := WorkerFace.new()
	face.set_worker(worker.definition)
	face.custom_minimum_size = Vector2(62, 62)
	content.add_child(face)
	var label := Label.new()
	label.text = worker.definition.display_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", 15)
	content.add_child(label)
	button.add_child(content)
	return button


static func _slot_style(empty: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = EMPTY_COLOR if empty else FILLED_COLOR
	box.border_color = EMPTY_BORDER if empty else FILLED_BORDER
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	return box
