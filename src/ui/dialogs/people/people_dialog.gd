class_name PeopleDialog
extends Control
## İnsan kaynakları penceresi (görev 4.2, 4.3).
##   Başvurular: aday listesi; özgeçmiş, referans araması, görüşme ve teklif.
##   Personel: işçiler ve yöneticiler; maaş, yan haklar (kaldırılabilir), işten çıkarma.

const FONT_SIZE := 16
const TITLE_SIZE := 22
const TRAIT_NAMES: Dictionary[String, String] = {
	"harsh": "Sert",
	"favoritism": "Kayırmacı",
	"scheming": "İş çeviriyor",
	"overpromise": "Fazla söz veriyor",
	"stubborn": "Yeniliğe kapalı",
}
const WAGE_OPTIONS: Array[Array] = [
	["Düşük (%90)", 0.9], ["Beklenen", 1.0], ["Cömert (%115)", 1.15]
]

var _session: GameSession
var _selected: StringName = &""
var _wage_ratio := 1.0
var _perk_checks: Dictionary[StringName, CheckBox] = {}
var _message := ""

@onready var _candidate_list: VBoxContainer = %CandidateList
@onready var _detail: VBoxContainer = %Detail
@onready var _staff_list: VBoxContainer = %StaffList
@onready var _close_button: Button = %CloseButton
@onready var _confirm: ConfirmDialog = %ConfirmDialog


func _ready() -> void:
	_close_button.pressed.connect(func() -> void: UiAnim.close(self))


func bind(session: GameSession) -> void:
	_session = session
	session.hiring.candidate_changed.connect(_refresh.unbind(1))
	session.workers.worker_added.connect(_refresh.unbind(1))
	session.workers.worker_removed.connect(_refresh.unbind(1))
	session.managers.manager_hired.connect(_refresh.unbind(1))
	session.managers.manager_left.connect(_refresh.unbind(2))
	session.economy.money_changed.connect(_refresh.unbind(1))
	session.time.phase_changed.connect(_refresh.unbind(1))


func open() -> void:
	UiAnim.open(self)
	_refresh()


func open_candidates() -> Array[CandidateDef]:
	return _session.hiring.open_candidates(_session.time.day, _session.facility.stage)


func select_candidate(candidate_id: StringName) -> void:
	_selected = candidate_id
	_wage_ratio = 1.0
	_message = ""
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	_clear(_candidate_list)
	var candidates := open_candidates()
	if (
		_selected != &""
		and not candidates.any(func(c: CandidateDef) -> bool: return c.id == _selected)
	):
		_selected = &""
	if candidates.is_empty():
		_candidate_list.add_child(_label("Şu an açık başvuru yok.", FONT_SIZE))
	for candidate in candidates:
		var button := Button.new()
		button.name = String(candidate.id).to_pascal_case()
		button.toggle_mode = true
		button.button_pressed = candidate.id == _selected
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(250, 56)
		button.add_theme_font_size_override("font_size", 15)
		button.text = (
			"%s\n%s · son %d. gün"
			% [candidate.worker.display_name, _role_name(candidate), candidate.deadline_day()]
		)
		button.pressed.connect(select_candidate.bind(candidate.id))
		_candidate_list.add_child(button)
	_refresh_detail()
	_refresh_staff()


func _refresh_detail() -> void:
	_clear(_detail)
	_perk_checks.clear()
	if _selected == &"":
		_detail.add_child(_label("Soldan bir aday seç.", FONT_SIZE))
		return
	var candidate := _session.data.candidates[_selected]
	var hiring := _session.hiring
	_detail.add_child(
		_label("%s, %d" % [candidate.worker.display_name, candidate.worker.age], TITLE_SIZE)
	)
	_detail.add_child(
		_label(
			(
				"%s · beklediği maaş %s/gün"
				% [_role_name(candidate), UiFormat.money(candidate.expected_wage)]
			),
			FONT_SIZE
		)
	)
	if candidate.is_manager():
		_detail.add_child(_label(_session.data.manager_classes[candidate.role].description, 14))
	var cv := (
		'Eğitim: %s\nDeneyim: %s\nİddiası: "%s"'
		% [candidate.education, "; ".join(candidate.history), candidate.claim]
	)
	_detail.add_child(_label(cv, FONT_SIZE))
	if candidate.id in hiring.referenced:
		_detail.add_child(
			_label("Referans: %s" % candidate.reference_truth, FONT_SIZE, Color(0.6, 0.85, 1.0))
		)
	else:
		var reference := _button("Referansı ara (%s)" % UiFormat.money(HiringSystem.REFERENCE_COST))
		reference.name = "ReferenceButton"
		reference.pressed.connect(_on_reference_pressed)
		_detail.add_child(reference)
	if hiring.interview_ranges.has(candidate.id):
		var found := hiring.interview_ranges[candidate.id]
		_detail.add_child(
			_label(
				(
					'Görüşme: izlenim "%s", hız tahmini %d–%d'
					% [candidate.worker.first_impression, found.x, found.y]
				),
				FONT_SIZE,
				Color(0.6, 0.85, 1.0)
			)
		)
	else:
		var interview := _button("Görüşmeye çağır")
		interview.name = "InterviewButton"
		interview.pressed.connect(func() -> void: _session.hiring.interview(_selected))
		_detail.add_child(interview)
	_detail.add_child(HSeparator.new())
	if candidate.id in hiring.countered:
		_detail.add_child(
			_label(
				"Aday pazarlık istiyor: beklediği maaş ve yan haklar.",
				FONT_SIZE,
				Color(1.0, 0.8, 0.45)
			)
		)
	var wages := HBoxContainer.new()
	for option in WAGE_OPTIONS:
		var wage_button := Button.new()
		wage_button.toggle_mode = true
		wage_button.button_pressed = is_equal_approx(_wage_ratio, option[1])
		wage_button.text = "%s\n%s" % [option[0], UiFormat.money(_wage_for(candidate, option[1]))]
		wage_button.custom_minimum_size = Vector2(130, 52)
		wage_button.add_theme_font_size_override("font_size", 14)
		wage_button.pressed.connect(_on_wage_chosen.bind(option[1]))
		wages.add_child(wage_button)
	_detail.add_child(wages)
	for perk_id in candidate.perks:
		var perk: PerkDef = _session.data.perks[perk_id]
		var check := CheckBox.new()
		check.button_pressed = true
		check.text = "%s (%s/gün)" % [perk.display_name, UiFormat.money(perk.daily_cost)]
		check.add_theme_font_size_override("font_size", 15)
		_perk_checks[perk_id] = check
		_detail.add_child(check)
	var offer := _button("Teklif ver")
	offer.name = "OfferButton"
	offer.theme_type_variation = &"ConfirmButton"
	offer.pressed.connect(_on_offer_pressed)
	_detail.add_child(offer)
	if _message != "":
		_detail.add_child(_label(_message, FONT_SIZE, Color(1.0, 0.85, 0.5)))


func _refresh_staff() -> void:
	_clear(_staff_list)
	for worker in _session.workers.worker_list():
		var info := (
			"%s · İşçi · %s/gün" % [worker.definition.display_name, UiFormat.money(worker.wage)]
		)
		if worker.original:
			info += " · ilk ekip"
		_staff_list.add_child(_staff_row(worker.id(), info, worker.perks, false))
	for manager in _session.managers.managers:
		var info := (
			"%s · %s · %s/gün"
			% [
				manager.candidate.worker.display_name,
				manager.class_def.display_name,
				UiFormat.money(manager.wage)
			]
		)
		if manager.traits_revealed() and not manager.candidate.hidden_traits.is_empty():
			var names: PackedStringArray = []
			for trait_name in manager.candidate.hidden_traits:
				names.append(TRAIT_NAMES.get(trait_name, trait_name))
			info += "\nHuyu: " + ", ".join(names)
		_staff_list.add_child(_staff_row(manager.id(), info, manager.perks, true))


func _staff_row(
	person_id: StringName, info: String, perks: Array[StringName], is_manager: bool
) -> Control:
	var panel := PanelContainer.new()
	panel.name = String(person_id).to_pascal_case()
	var box := VBoxContainer.new()
	panel.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	var label := _label(info, FONT_SIZE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var fire := Button.new()
	fire.name = "FireButton"
	fire.theme_type_variation = &"DangerButton"
	fire.text = "İşten çıkar"
	fire.custom_minimum_size = Vector2(120, 44)
	fire.pressed.connect(_ask_fire.bind(person_id, is_manager))
	row.add_child(fire)
	for perk_id in perks:
		var perk_row := HBoxContainer.new()
		var perk_name: String = (
			_session.data.perks[perk_id].display_name
			if _session.data.perks.has(perk_id)
			else String(perk_id)
		)
		var perk_label := _label("  Yan hak: %s" % perk_name, 14)
		perk_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		perk_row.add_child(perk_label)
		var revoke := Button.new()
		revoke.text = "Kaldır"
		revoke.theme_type_variation = &"DangerButton"
		revoke.custom_minimum_size = Vector2(90, 36)
		revoke.pressed.connect(_session.revoke_perk.bind(person_id, perk_id))
		perk_row.add_child(revoke)
		box.add_child(perk_row)
	return panel


## İşten çıkarma geri alınamaz: önce sorulur.
func _ask_fire(person_id: StringName, is_manager: bool) -> void:
	var person_name := ""
	var detail := "Bu işlem geri alınamaz."
	var action: Callable
	if is_manager:
		person_name = _session.managers.get_manager(person_id).candidate.worker.display_name
		action = _session.fire_manager.bind(person_id)
	else:
		person_name = _session.workers.workers[person_id].definition.display_name
		detail += " Diğer çalışanların morali düşer."
		action = _session.fire_worker.bind(person_id)
	_confirm.ask("%s işten çıkarılsın mı?" % person_name, detail, "İşten çıkar", action)


func _role_name(candidate: CandidateDef) -> String:
	if not candidate.is_manager():
		return "İşçi"
	return _session.data.manager_classes[candidate.role].display_name


func _wage_for(candidate: CandidateDef, ratio: float) -> int:
	return roundi(candidate.expected_wage * ratio / 50.0) * 50


func _on_wage_chosen(ratio: float) -> void:
	_wage_ratio = ratio
	_refresh_detail()


func _on_reference_pressed() -> void:
	_session.call_reference(_selected)


func _on_offer_pressed() -> void:
	var candidate := _session.data.candidates[_selected]
	var perks: Array[StringName] = []
	for perk_id in _perk_checks:
		if _perk_checks[perk_id].button_pressed:
			perks.append(perk_id)
	var name := candidate.worker.display_name
	match _session.make_offer(_selected, _wage_for(candidate, _wage_ratio), perks):
		HiringSystem.Result.ACCEPTED:
			_message = ""
			_selected = &""
			Game.notify("%s işe başladı." % name)
		HiringSystem.Result.COUNTER:
			_message = (
				"%s pazarlık yapıyor: beklediği maaşı ve istediği yan hakları istiyor." % name
			)
		HiringSystem.Result.REJECTED:
			_message = ""
			_selected = &""
			Game.notify("%s teklifi reddetti." % name)
		_:
			_message = "Bu aday artık müsait değil."
	_refresh()


func _label(text: String, size: int, color: Color = Color(0.93, 0.95, 0.98)) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 46)
	button.add_theme_font_size_override("font_size", 16)
	return button


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
