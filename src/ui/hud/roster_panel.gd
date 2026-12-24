class_name RosterPanel
extends MarginContainer
## Sağdaki işçi listesi: her işçi için bir kart (ad, ilk izlenim, çalıştığı yer).
## Karta dokunmak işçiyi seçer; seçimden sonra bir tezgaha dokunmak onu oraya atar.

signal worker_selected(worker_id: StringName)

const CARD_MIN_SIZE := Vector2(230, 62)
const CARD_FONT_SIZE := 17

var _session: GameSession
var _cards: Dictionary[StringName, Button] = {}
var _selected: StringName = &""

@onready var _cards_box: VBoxContainer = %Cards
@onready var _hint_label: Label = %HintLabel


func bind(session: GameSession) -> void:
	_session = session
	for child in _cards_box.get_children():
		child.queue_free()
	_cards.clear()
	for worker in session.workers.worker_list():
		var card := Button.new()
		card.name = String(worker.id()).to_pascal_case() + "Card"
		card.toggle_mode = true
		card.custom_minimum_size = CARD_MIN_SIZE
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.add_theme_font_size_override("font_size", CARD_FONT_SIZE)
		card.pressed.connect(_on_card_pressed.bind(worker.id()))
		_cards_box.add_child(card)
		_cards[worker.id()] = card
	session.workers.assignment_changed.connect(_refresh.unbind(3))
	_refresh()


func set_selected(worker_id: StringName) -> void:
	_selected = worker_id
	_refresh()


func _refresh() -> void:
	for worker in _session.workers.worker_list():
		var card := _cards[worker.id()]
		var place := "Boşta"
		if worker.is_assigned():
			place = _session.data.stations[worker.station_id].display_name
		card.text = (
			"%s\n%s · %s"
			% [worker.definition.display_name, worker.definition.first_impression, place]
		)
		card.set_pressed_no_signal(worker.id() == _selected)
	_hint_label.text = "Şimdi bir tezgaha dokun" if _selected != &"" else "İşçi seç"


func _on_card_pressed(worker_id: StringName) -> void:
	worker_selected.emit(worker_id)
