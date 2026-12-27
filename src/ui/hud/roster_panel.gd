class_name RosterPanel
extends MarginContainer
## Sağdaki işçi listesi: her işçi için bir kart (ad, ilk izlenim, çalıştığı yer).
## Karta dokunmak işçiyi seçer ve bilgisini gösterir; atama tezgah penceresinden yapılır.
## Seçili işçinin tahmini değerleri (görev 2.1) kartların altında gösterilir: gerçek sayılar
## asla gösterilmez.

signal worker_selected(worker_id: StringName)

const CARD_MIN_SIZE := Vector2(230, 60)
const CARD_FONT_SIZE := 15
const DETAIL_FONT_SIZE := 15
const FACE_SIZE := Vector2(48, 48)
const STAT_NAMES: Dictionary[StringName, String] = {
	&"speed": "Hız",
	&"attention": "Dikkat",
	&"stamina": "Dayanıklılık",
	&"morale": "Moral",
	&"teamwork": "Ekip uyumu",
}

var _session: GameSession
var _cards: Dictionary[StringName, Button] = {}
var _selected: StringName = &""
var _stat_bars: Dictionary[StringName, StatRangeBar] = {}
var _stat_values: Dictionary[StringName, Label] = {}

@onready var _cards_box: VBoxContainer = %Cards
@onready var _hint_label: Label = %HintLabel
@onready var _details: VBoxContainer = %Details
@onready var _details_title: Label = %DetailsTitle
@onready var _stats_grid: GridContainer = %StatsGrid


func _ready() -> void:
	for stat in WorkerDef.STAT_KEYS:
		var name_label := Label.new()
		name_label.text = STAT_NAMES[stat]
		name_label.add_theme_font_size_override("font_size", DETAIL_FONT_SIZE)
		var bar := StatRangeBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var value := Label.new()
		value.name = String(stat).to_pascal_case() + "Value"
		value.custom_minimum_size = Vector2(52, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_font_size_override("font_size", DETAIL_FONT_SIZE)
		# Değer ikonları değer adlarıyla aynı adı taşır.
		_stats_grid.add_child(UiKit.icon(String(stat), 18, UiPalette.MUTED))
		_stats_grid.add_child(name_label)
		_stats_grid.add_child(bar)
		_stats_grid.add_child(value)
		_stat_bars[stat] = bar
		_stat_values[stat] = value


func bind(session: GameSession) -> void:
	_session = session
	session.workers.worker_added.connect(_rebuild_cards.unbind(1))
	session.workers.worker_removed.connect(_on_worker_removed)
	session.workers.assignment_changed.connect(_refresh.unbind(3))
	session.knowledge.estimate_changed.connect(_on_estimate_changed)
	_rebuild_cards()


func _on_worker_removed(worker_id: StringName) -> void:
	if _selected == worker_id:
		_selected = &""
	_rebuild_cards()


func _rebuild_cards() -> void:
	var session := _session
	for child in _cards_box.get_children():
		_cards_box.remove_child(child)
		child.queue_free()
	_cards.clear()
	for worker in session.workers.worker_list():
		var card := Button.new()
		card.name = String(worker.id()).to_pascal_case() + "Card"
		card.toggle_mode = true
		card.custom_minimum_size = CARD_MIN_SIZE
		card.theme_type_variation = &"RowButton"
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.add_child(RosterPanel.make_face(worker.definition, FACE_SIZE))
		card.add_theme_font_size_override("font_size", CARD_FONT_SIZE)
		card.pressed.connect(_on_card_pressed.bind(worker.id()))
		_cards_box.add_child(card)
		_cards[worker.id()] = card
	_refresh()


## Satır düğmesinin soluna konan yüz.
static func make_face(definition: WorkerDef, side: Vector2) -> WorkerFace:
	var face := WorkerFace.new()
	face.set_worker(definition)
	face.custom_minimum_size = side
	face.size = side
	face.position = Vector2(9, 5)
	return face


func set_selected(worker_id: StringName) -> void:
	_selected = worker_id
	_refresh()


## Seçili işçinin bir değerinin ekranda görünen metni ("40–80", "?").
func shown_text(stat: StringName) -> String:
	return _stat_values[stat].text


func _refresh() -> void:
	for worker in _session.workers.worker_list():
		var card := _cards[worker.id()]
		var place := "Boşta"
		if worker.is_assigned():
			var type_id := _session.production.stations[worker.station_id].type_id
			place = _session.data.stations[type_id].display_name
		card.text = (
			"%s\n%s · %s"
			% [worker.definition.display_name, worker.definition.first_impression, place]
		)
		card.set_pressed_no_signal(worker.id() == _selected)
	_hint_label.text = (
		"Atamak için tezgaha dokun" if _selected != &"" else "Bilgi için çalışana dokun"
	)
	_refresh_details()


func _refresh_details() -> void:
	_details.visible = _selected != &""
	if _selected == &"":
		return
	var definition := _session.workers.workers[_selected].definition
	_details_title.text = "%s, %d" % [definition.display_name, definition.age]
	for stat in WorkerDef.STAT_KEYS:
		var estimate := _session.knowledge.estimate(_selected, stat)
		_stat_bars[stat].set_estimate(estimate)
		_stat_values[stat].text = estimate.text()


func _on_estimate_changed(worker_id: StringName, _stat: StringName) -> void:
	if worker_id == _selected:
		_refresh_details()


func _on_card_pressed(worker_id: StringName) -> void:
	worker_selected.emit(worker_id)
