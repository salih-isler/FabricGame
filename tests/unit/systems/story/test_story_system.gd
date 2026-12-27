extends GutTest
## Hikaye olayları, seçimler ve sonuçları (görev 2.5), etkilerin ertesi güne geçmesi (görev 2.6).

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_data.config.story_enabled = true
	_data.config.defect_base_chance = 0.0
	_session = GameSession.new(4, _data)
	# Üretim yapılmıyor: maaş ve taksitler ödenebilsin diye kasa dolu.
	_session.economy.money = 10000000


func _end_day() -> void:
	_session.time.start_workday()
	while _session.time.phase == TimeSystem.Phase.WORKDAY:
		_session.tick_minute()


func _to_morning_of(day: int) -> void:
	while _session.time.day < day:
		while _session.story.has_pending():
			_session.choose(_first_non_ending_choice())
		_end_day()
		while _session.story.has_pending():
			_session.choose(_first_non_ending_choice())
		_session.advance_day()


func _first_non_ending_choice() -> int:
	var event := _session.story.current()
	for index in event.choices.size():
		var choice := event.choices[index]
		var ends := choice.effects.any(func(e: StoryEffectDef) -> bool: return e.type == "end_game")
		if not ends and _session.is_choice_available(choice):
			return index
	return 0


func test_real_events_are_valid() -> void:
	assert_eq(_data.errors, [] as Array[String], "\n".join(_data.errors))
	assert_gt(_data.events.size(), 0)


func test_first_card_waits_with_first_order() -> void:
	assert_false(_session.story.has_pending(), "İlk hafta kart yok")
	_to_morning_of(8)
	assert_true(_session.story.has_pending())
	assert_eq(_session.story.current().id, &"day1_morning_intro")
	assert_false(_session.can_start_day())


func test_choose_resolves_and_applies_effects() -> void:
	_to_morning_of(8)
	var before := _session.workers.workers[&"emre"].morale
	_session.choose(0)
	assert_false(_session.story.has_pending())
	assert_true(&"day1_morning_intro" in _session.story.seen)
	assert_gt(_session.workers.workers[&"emre"].morale, before)
	assert_true(_session.can_start_day())


func test_event_seen_only_once() -> void:
	_to_morning_of(8)
	_session.choose(0)
	_session.story.check(8, EventDef.WHEN_MORNING, _session.story_context())
	assert_false(_session.story.has_pending())


func test_branch_depends_on_rejects() -> void:
	# Hatalı ürün azsa teşekkür, çoksa sallanan sandalyeler kartı gelir.
	_to_morning_of(9)
	var context := _session.story_context()
	_to_morning_of(10)
	assert_eq(_session.story.current().id, &"day2_morning_happy_customer")

	var other := StorySystem.new(_data)
	context.rejected = 30
	other.check(10, EventDef.WHEN_MORNING, context)
	assert_eq(other.current().id, &"day2_morning_wobbly_chairs")


func test_uncle_offer_sell_ends_game() -> void:
	_to_morning_of(12)
	assert_eq(_session.story.current().id, &"day3_morning_uncle_offer")
	watch_signals(_session)
	_session.choose(0)
	assert_true(_session.is_over)
	assert_eq(_session.ending_id, &"sold")
	assert_signal_emitted(_session, "game_over")


func test_refusing_uncle_sets_flag() -> void:
	_to_morning_of(12)
	_session.choose(1)
	assert_true(_session.story.has_flag(&"amca_reddedildi"))
	assert_false(_session.is_over)


func test_timed_effect_lasts_and_expires() -> void:
	# "Seçim ertesi günü değiştiriyor, süresi dolunca bitiyor" şartı: 12. gün kararsızlık 2 gün.
	_to_morning_of(12)
	_session.choose(2)
	assert_true(_session.effects.has_effect(&"belirsizlik"))
	_end_day()
	assert_true(_session.effects.has_effect(&"belirsizlik"), "Ertesi gün sürüyor")
	_session.advance_day()
	_end_day()
	assert_false(_session.effects.has_effect(&"belirsizlik"), "İki gün sonunda biter")


func test_rush_order_accepted_by_choice() -> void:
	_to_morning_of(16)
	assert_eq(_session.story.current().id, &"day5_morning_rush_order")
	_session.choose(0)
	var accepted: Array[StringName] = []
	for order in _session.economy.accepted:
		accepted.append(order.id())
	assert_has(accepted, &"day5_acil_masa")
	assert_true(_session.effects.has_effect(&"fazla_mesai"))


func test_choice_requirement_disables_option() -> void:
	_to_morning_of(20)
	var event := _session.story.current()
	assert_eq(event.id, &"day6_morning_saw_breaks")
	_session.economy.money = 1000
	assert_false(_session.is_choice_available(event.choices[1]), "Yeni testere parası yok")
	assert_null(_session.choose(1))
	assert_true(_session.story.has_pending(), "Seçilemeyen seçenek kartı kapatmaz")


func test_saw_breakdown_stops_cutting() -> void:
	_to_morning_of(20)
	_session.economy.money = 50000
	_session.choose(0)
	var cutting := _session.production.stations[&"cutting"]
	assert_true(cutting.is_broken())
	_session.workers.assign(&"emre", &"cutting")
	_session.time.start_workday()
	_session.release_product(&"chair")
	for i in 60:
		_session.tick_minute()
	assert_eq(cutting.progress, 0.0, "Arızalı istasyon çalışmaz")
	for i in 200:
		_session.tick_minute()
	assert_false(cutting.is_broken(), "Süre dolunca tamir olur")


func _offer_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for offer in _session.economy.offers:
		ids.append(offer.id)
	return ids


func test_angry_cafe_skips_later_order() -> void:
	_session.economy.open_day(14, _session.story_context())
	assert_has(_offer_ids(), &"day6_kose_kafe", "Bayrak yokken teklif gelir")
	_session.story.set_flag(&"kose_kafe_kizgin")
	_session.economy.open_day(14, _session.story_context())
	assert_does_not_have(_offer_ids(), &"day6_kose_kafe", "Kafe kızgınsa teklif gelmez")


func test_money_effect_in_day_report() -> void:
	_to_morning_of(16)
	_session.economy.money = 20000
	var before := _session.economy.money
	_session.choose(1)
	assert_eq(_session.economy.money, before - 1200)
	_end_day()
	assert_eq(_session.last_report.other, -1200)


func test_ledger_card_on_installment_evening() -> void:
	_data.config.debt_installments = {}
	_to_morning_of(14)
	while _session.story.has_pending():
		_session.choose(_first_non_ending_choice())
	_end_day()
	assert_eq(_session.story.current().id, &"day7_evening_ledger")
	_session.choose(0)
	assert_false(_session.is_over, "Defter sonu değil, hikaye sürer")
	assert_true(_session.story.has_flag(&"defter_bulundu"))
