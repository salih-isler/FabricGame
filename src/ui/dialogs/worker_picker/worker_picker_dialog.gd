class_name WorkerPickerDialog
extends Control
## Atama kutusuna dokununca açılan çalışan listesi. Boştakiler üstte, bir tezgaha atanmış
## olanlar altta durur. Değerlerin yalnız tahmini gösterilir.

const ROW_HEIGHT := 66.0
const NAME_FONT_SIZE := 18
const DETAIL_FONT_SIZE := 14
const DETAIL_COLOR := Color(0.75, 0.71, 0.65)
const HEADER_COLOR := Color(0.95, 0.75, 0.4)
const SHOWN_STATS: Array[StringName] = [&"speed", &"attention"]

var station_id: StringName = &""
var slot := 0
var _session: GameSession

@onready var _title: Label = %Title
@onready var _rows: VBoxContainer = %Rows
@onready var _free_button: Button = %FreeButton


func _ready() -> void:
	%CloseButton.pressed.connect(UiAnim.close.bind(self))
	_free_button.pressed.connect(_on_free_pressed)


func bind(session: GameSession) -> void:
	_session = session
	session.workers.assignment_changed.connect(_on_workers_changed.unbind(3))
	session.workers.worker_added.connect(_on_workers_changed.unbind(1))
	session.workers.worker_removed.connect(_on_workers_changed.unbind(1))


func open(p_station_id: StringName, p_slot: int) -> void:
	station_id = p_station_id
	slot = p_slot
	_refresh()
	UiAnim.open(self)


## Listedeki sıra: önce boştakiler, sonra tezgahı olanlar (kendi içlerinde sabit sırayla).
func ordered_workers() -> Array[WorkerState]:
	var idle: Array[WorkerState] = []
	var assigned: Array[WorkerState] = []
	for worker in _session.workers.worker_list():
		if worker.is_assigned():
			assigned.append(worker)
		else:
			idle.append(worker)
	return idle + assigned


func row(worker_id: StringName) -> Button:
	return _rows.get_node_or_null(String(worker_id).to_pascal_case() + "Row") as Button


func _on_workers_changed() -> void:
	if UiAnim.is_shown(self):
		_refresh()


func _refresh() -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_title.text = "%s: çalışan seç" % _station_name(station_id)
	_free_button.visible = _session.workers.worker_in_slot(station_id, slot) != null
	var in_assigned := false
	var first := true
	for worker in ordered_workers():
		if first or worker.is_assigned() != in_assigned:
			in_assigned = worker.is_assigned()
			_rows.add_child(_make_header("Tezgahı olanlar" if in_assigned else "Boştakiler"))
		first = false
		_rows.add_child(_make_row(worker))


func _make_header(text: String) -> Label:
	var header := Label.new()
	header.text = text
	header.add_theme_font_size_override("font_size", DETAIL_FONT_SIZE)
	header.add_theme_color_override("font_color", HEADER_COLOR)
	return header


func _make_row(worker: WorkerState) -> Button:
	var button := Button.new()
	button.name = String(worker.id()).to_pascal_case() + "Row"
	button.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	button.pressed.connect(_on_row_pressed.bind(worker.id()))
	button.disabled = worker.station_id == station_id
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 12)
	button.add_child(line)
	var face := WorkerFace.new()
	face.set_worker(worker.definition)
	line.add_child(face)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation", 0)
	line.add_child(texts)
	texts.add_child(_make_label(worker.definition.display_name, NAME_FONT_SIZE, Color.WHITE))
	texts.add_child(_make_label(_estimates_text(worker), DETAIL_FONT_SIZE, DETAIL_COLOR))
	var place := "Boşta"
	if worker.station_id == station_id:
		place = "Burada çalışıyor"
	elif worker.is_assigned():
		place = _station_name(worker.station_id)
	var place_label := _make_label(place, DETAIL_FONT_SIZE, DETAIL_COLOR)
	place_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(place_label)
	return button


func _estimates_text(worker: WorkerState) -> String:
	var parts: Array[String] = [worker.definition.first_impression]
	for stat in SHOWN_STATS:
		var estimate := _session.knowledge.estimate(worker.id(), stat)
		parts.append("%s %s" % [RosterPanel.STAT_NAMES[stat], estimate.text()])
	return " · ".join(parts)


static func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _station_name(id: StringName) -> String:
	return _session.data.stations[_session.facility.type_of(id)].display_name


func _on_row_pressed(worker_id: StringName) -> void:
	# Önce kapanır: atama listeyi yenileyip basılan satırı silmesin.
	UiAnim.close(self)
	_session.workers.assign(worker_id, station_id, slot)


func _on_free_pressed() -> void:
	UiAnim.close(self)
	var worker := _session.workers.worker_in_slot(station_id, slot)
	if worker != null:
		_session.workers.unassign(worker.id())
