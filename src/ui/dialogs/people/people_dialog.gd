class_name PeopleDialog
extends Control
## İnsan kaynakları penceresi (görev 4.2, 4.3).
##   Başvurular: aday listesi; özgeçmiş, referans araması, görüşme ve teklif.
##   Personel: işçiler ve yöneticiler; maaş, yan haklar (kaldırılabilir), işten çıkarma.

const PHOTO_SIZE := Vector2(92, 108)
const FIELD_WIDTH := 84.0
const FACE_SIZE := Vector2(46, 46)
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
	UiKit.clear(_candidate_list)
	var candidates := open_candidates()
	if (
		_selected != &""
		and not candidates.any(func(c: CandidateDef) -> bool: return c.id == _selected)
	):
		_selected = &""
	if candidates.is_empty():
		_candidate_list.add_child(UiKit.paragraph("Şu an açık başvuru yok.", &"NoteLabel"))
	for candidate in candidates:
		var button := Button.new()
		button.name = String(candidate.id).to_pascal_case()
		button.toggle_mode = true
		button.button_pressed = candidate.id == _selected
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.theme_type_variation = &"RowButton"
		button.custom_minimum_size = Vector2(276, 60)
		button.clip_text = true
		button.add_child(RosterPanel.make_face(candidate.worker, FACE_SIZE))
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
	UiKit.clear(_detail)
	_perk_checks.clear()
	if _selected == &"":
		if not open_candidates().is_empty():
			_detail.add_child(UiKit.label("Soldan bir aday seç.", &"NoteLabel"))
		return
	var candidate := _session.data.candidates[_selected]
	_detail.add_child(_make_heading(candidate))
	_add_field("Eğitim", candidate.education)
	_add_field("Deneyim", "; ".join(candidate.history))
	_add_field("İddiası", '"%s"' % candidate.claim)
	_add_checks(candidate)
	_detail.add_child(HSeparator.new())
	_add_offer_form(candidate)
	if _message != "":
		_detail.add_child(UiKit.paragraph(_message, &"StrongLabel", UiPalette.BAD))


## Personel formunun başı: vesikalık, ad, görev ve beklenen maaş.
func _make_heading(candidate: CandidateDef) -> Control:
	var row := UiKit.row(16)
	var photo := Portrait.new()
	photo.custom_minimum_size = PHOTO_SIZE
	photo.set_worker(candidate.worker)
	row.add_child(photo)
	var texts := UiKit.column(4)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(texts)
	var title := "%s, %d" % [candidate.worker.display_name, candidate.worker.age]
	texts.add_child(UiKit.paragraph(title, &"TitleLabel"))
	texts.add_child(UiKit.label(_role_name(candidate), &"StrongLabel"))
	if candidate.is_manager():
		var description := _session.data.manager_classes[candidate.role].description
		texts.add_child(UiKit.paragraph(description, &"NoteLabel"))
	var facts := UiKit.row(18)
	texts.add_child(facts)
	var wage := "%s/gün bekliyor" % UiFormat.money(candidate.expected_wage)
	facts.add_child(UiKit.fact("money", wage, UiPalette.INK))
	var deadline := "son %d. gün" % candidate.deadline_day()
	facts.add_child(UiKit.fact("calendar", deadline, UiPalette.INK))
	return row


func _add_field(field: String, value: String, color := Color.TRANSPARENT) -> void:
	var row := UiKit.row(10)
	var title := UiKit.label(field, &"NoteLabel")
	title.custom_minimum_size = Vector2(FIELD_WIDTH, 0)
	title.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(title)
	var text := UiKit.paragraph(value, &"", color)
	text.add_theme_font_size_override("font_size", 16)
	row.add_child(text)
	_detail.add_child(row)


## Referans ve görüşme: yapılmadıysa düğmesi, yapıldıysa sonucu durur.
func _add_checks(candidate: CandidateDef) -> void:
	var hiring := _session.hiring
	var buttons := UiKit.row(10)
	if candidate.id in hiring.referenced:
		_add_field("Referans", candidate.reference_truth.trim_prefix("Referans: "), UiPalette.LINK)
	else:
		var text := "Referansı ara (%s)" % UiFormat.money(HiringSystem.REFERENCE_COST)
		var reference := UiKit.wide_button(text, "phone")
		reference.name = "ReferenceButton"
		reference.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reference.pressed.connect(_on_reference_pressed)
		buttons.add_child(reference)
	if hiring.interview_ranges.has(candidate.id):
		var found := hiring.interview_ranges[candidate.id]
		var result := (
			'İzlenim "%s", hız tahmini %d–%d'
			% [candidate.worker.first_impression, found.x, found.y]
		)
		_add_field("Görüşme", result, UiPalette.LINK)
	else:
		var interview := UiKit.wide_button("Görüşmeye çağır", "chat")
		interview.name = "InterviewButton"
		interview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		interview.pressed.connect(func() -> void: _session.hiring.interview(_selected))
		buttons.add_child(interview)
	if buttons.get_child_count() > 0:
		_detail.add_child(buttons)
	else:
		buttons.free()


## Teklif: maaş seçimi, yan haklar ve "Teklif ver".
func _add_offer_form(candidate: CandidateDef) -> void:
	_detail.add_child(UiKit.label("Teklifin", &"HeadLabel"))
	if candidate.id in _session.hiring.countered:
		var note := "Aday pazarlık istiyor: beklediği maaş ve yan haklar."
		_detail.add_child(UiKit.paragraph(note, &"StrongLabel", UiPalette.BAD))
	var wages := UiKit.row(6)
	for option in WAGE_OPTIONS:
		var wage := UiFormat.money(_wage_for(candidate, option[1]))
		var button := UiKit.button("%s\n%s" % [option[0], wage], "", &"", Vector2(0, 58))
		button.toggle_mode = true
		button.button_pressed = is_equal_approx(_wage_ratio, option[1])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 15)
		button.pressed.connect(_on_wage_chosen.bind(option[1]))
		wages.add_child(button)
	_detail.add_child(wages)
	var bottom := UiKit.row(12)
	_detail.add_child(bottom)
	var perks := HFlowContainer.new()
	perks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	perks.add_theme_constant_override("h_separation", 8)
	bottom.add_child(perks)
	for perk_id in candidate.perks:
		var perk: PerkDef = _session.data.perks[perk_id]
		var check := CheckBox.new()
		check.button_pressed = true
		check.text = "%s (%s/gün)" % [perk.display_name, UiFormat.money(perk.daily_cost)]
		check.add_theme_font_size_override("font_size", 16)
		_perk_checks[perk_id] = check
		perks.add_child(check)
	var offer := UiKit.wide_button("Teklif ver", "check", &"ConfirmButton", Vector2(210, 54))
	offer.name = "OfferButton"
	offer.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	offer.pressed.connect(_on_offer_pressed)
	bottom.add_child(offer)


func _refresh_staff() -> void:
	UiKit.clear(_staff_list)
	for worker in _session.workers.worker_list():
		var role := "İşçi, ilk ekipten" if worker.original else "İşçi"
		_staff_list.add_child(
			_staff_row(worker.definition, role, worker.wage, worker.perks, worker.id(), false)
		)
	for manager in _session.managers.managers:
		var role := manager.class_def.display_name
		if manager.traits_revealed() and not manager.candidate.hidden_traits.is_empty():
			var names: PackedStringArray = []
			for trait_name in manager.candidate.hidden_traits:
				names.append(TRAIT_NAMES.get(trait_name, trait_name))
			role += ". Huyu: " + ", ".join(names)
		_staff_list.add_child(
			_staff_row(
				manager.candidate.worker, role, manager.wage, manager.perks, manager.id(), true
			)
		)


func _staff_row(
	person: WorkerDef,
	role: String,
	wage: int,
	perks: Array[StringName],
	person_id: StringName,
	is_manager: bool
) -> Control:
	var panel := UiKit.panel(&"Slip")
	panel.name = String(person_id).to_pascal_case()
	var box := UiKit.column(6)
	panel.add_child(box)
	var row := UiKit.row(14)
	box.add_child(row)
	var face := WorkerFace.new()
	face.set_worker(person)
	row.add_child(face)
	var texts := UiKit.column(0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(texts)
	texts.add_child(UiKit.label(person.display_name, &"HeadLabel"))
	texts.add_child(UiKit.paragraph(role, &"NoteLabel"))
	row.add_child(UiKit.label(UiFormat.money(wage) + "/gün", &"FigureLabel"))
	var fire := UiKit.button("İşten çıkar", "fire", &"DangerButton", Vector2(150, 48))
	fire.name = "FireButton"
	fire.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fire.pressed.connect(_ask_fire.bind(person_id, is_manager))
	row.add_child(fire)
	for perk_id in perks:
		box.add_child(_perk_row(person_id, perk_id))
	return panel


func _perk_row(person_id: StringName, perk_id: StringName) -> Control:
	var perk: PerkDef = _session.data.perks.get(perk_id)
	var row := UiKit.row(10)
	row.add_child(UiKit.icon("plus", 14, UiPalette.MUTED))
	var perk_name := perk.display_name if perk != null else String(perk_id)
	row.add_child(UiKit.paragraph("Yan hak: %s" % perk_name, &"NoteLabel"))
	var revoke := UiKit.button("Kaldır", "", &"DangerButton", Vector2(100, 44))
	revoke.pressed.connect(_session.revoke_perk.bind(person_id, perk_id))
	row.add_child(revoke)
	return row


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
