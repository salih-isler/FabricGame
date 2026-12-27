class_name MachineSlots
extends VBoxContainer
## Sağdaki makine slotu: satın alınıp henüz yerleştirilmemiş makineler burada bekler (tür başına
## bir düğme, adetiyle). Düğme sürüklenip atölyeye bırakılınca makine kurulur; kısa dokunuş
## hücreye dokunarak yerleştirme kipini açar. Hesap yapmaz, yalnız sinyal yayar.

signal drag_started(type_id: StringName)
signal drag_moved(type_id: StringName, screen_position: Vector2)
signal drag_dropped(type_id: StringName, screen_position: Vector2)
signal slot_tapped(type_id: StringName)

## Parmak bu kadar pikselden fazla kayarsa sürükleme başlar.
const DRAG_THRESHOLD := 12.0
const SLOT_SIZE := Vector2(106, 84)
const PICTURE_SIZE := Vector2(84, 50)

var _session: GameSession
var _press_type: StringName = &""
var _press_position := Vector2.ZERO
var _dragging := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 3)
	hide()


func bind(session: GameSession) -> void:
	_session = session
	session.facility.inventory_changed.connect(_rebuild)
	_rebuild()


func is_dragging() -> bool:
	return _dragging


func slot_button(type_id: StringName) -> Button:
	return get_node_or_null(String(type_id).to_pascal_case() + "Slot") as Button


func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var counts: Dictionary[StringName, int] = {}
	for type_id in _session.facility.inventory:
		counts[type_id] = counts.get(type_id, 0) + 1
	visible = not counts.is_empty()
	if counts.is_empty():
		return
	var title := UiKit.label("Depo", &"StrongLabel", Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plate := StyleBoxFlat.new()
	plate.bg_color = UiPalette.INK
	plate.corner_radius_top_left = 6
	title.add_theme_stylebox_override("normal", plate)
	add_child(title)
	for type_id in IdSort.sorted(counts.keys()):
		var button := Button.new()
		button.name = String(type_id).to_pascal_case() + "Slot"
		button.custom_minimum_size = SLOT_SIZE
		button.theme_type_variation = &"ChoiceButton"
		var station := _session.data.stations[type_id]
		var content := UiKit.column(0)
		content.set_anchors_and_offsets_preset(
			Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6
		)
		content.add_child(SpritePicture.of_machine(station.visual, PICTURE_SIZE))
		var caption := UiKit.label(station.display_name, &"NoteLabel")
		caption.add_theme_font_size_override("font_size", 12)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		content.add_child(caption)
		if counts[type_id] > 1:
			var count := UiKit.label("×%d" % counts[type_id], &"HeadLabel")
			count.position = Vector2(8, 2)
			button.add_child(count)
		button.add_child(content)
		button.tooltip_text = "Sürükleyip atölyeye bırak"
		button.gui_input.connect(_on_slot_input.bind(type_id))
		add_child(button)


func _on_slot_input(event: InputEvent, type_id: StringName) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_type = type_id
			_press_position = event.global_position
			_dragging = false
		elif _press_type == type_id:
			if _dragging:
				drag_dropped.emit(type_id, event.global_position)
			else:
				slot_tapped.emit(type_id)
			_press_type = &""
			_dragging = false
	elif event is InputEventMouseMotion and _press_type == type_id:
		if not _dragging and event.global_position.distance_to(_press_position) > DRAG_THRESHOLD:
			_dragging = true
			drag_started.emit(type_id)
		if _dragging:
			drag_moved.emit(type_id, event.global_position)
