class_name StoryCard
extends Control
## Hikaye kartı (görev 2.5): konuşan, başlık, metin ve seçenekler. Seçimden sonra sonuç metni
## gösterilir; "Devam" ile seçim uygulanır ve sıradaki kart (varsa) açılır.

const CHOICE_FONT_SIZE := 18

## Verilirse kart pencere sırasına girer (başka pencere açıkken bekler).
var popups: PopupQueue
var _session: GameSession
var _chosen := -1

@onready var _portrait: Portrait = %Portrait
@onready var _speaker: Label = %Speaker
@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _choices: VBoxContainer = %Choices
@onready var _result_box: VBoxContainer = %ResultBox
@onready var _result: Label = %Result
@onready var _continue_button: Button = %ContinueButton


func _ready() -> void:
	_continue_button.pressed.connect(_on_continue_pressed)


func bind(session: GameSession) -> void:
	_session = session
	session.story.event_queued.connect(_on_event_queued.unbind(1))
	_request()


## Ekranda açık bir kart var mı?
func is_open() -> bool:
	return UiAnim.is_shown(self)


func _on_event_queued() -> void:
	if not UiAnim.is_shown(self):
		_request()


func _request() -> void:
	if popups == null:
		_show_current()
	elif _session.story.has_pending():
		popups.request(self, _show_current, PopupQueue.PRIORITY_STORY)


func _show_current() -> void:
	var event := _session.story.current()
	if event == null or _session.is_over:
		UiAnim.close(self)
		return
	_chosen = -1
	_show_portrait(event)
	_speaker.text = event.speaker
	_title.text = event.title
	_body.text = event.text
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for index in event.choices.size():
		var choice := event.choices[index]
		var button := Button.new()
		button.name = "Choice%d" % index
		button.text = choice.text
		button.theme_type_variation = &"ChoiceButton"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 54)
		button.add_theme_font_size_override("font_size", CHOICE_FONT_SIZE)
		button.disabled = not _session.is_choice_available(choice)
		button.pressed.connect(_on_choice_pressed.bind(index))
		_choices.add_child(button)
	_choices.show()
	_result_box.hide()
	UiAnim.open(self)


## Konuşan atölyeden biriyse kendi yüzüyle görünür.
func _show_portrait(event: EventDef) -> void:
	for worker in _session.data.workers.values():
		if worker.display_name == event.speaker:
			_portrait.set_worker(worker)
			return
	_portrait.set_speaker(event.speaker, event.portrait_color)


func _on_choice_pressed(index: int) -> void:
	var event := _session.story.current()
	if event == null:
		return
	_chosen = index
	_result.text = event.choices[index].result
	_choices.hide()
	_result_box.show()


func _on_continue_pressed() -> void:
	if _chosen >= 0:
		_session.choose(_chosen)
	_show_current()
