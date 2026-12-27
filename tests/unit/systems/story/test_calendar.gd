extends GutTest
## Oyunun takvimi: ilk hafta yalnız üretim ve satış; sipariş ve kartlar 8. günden sonra yavaş
## yavaş gelir.

const FIRST_ORDER_DAY := 8
const GENERATED_FROM := 15

var _data: GameData


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)


func test_first_week_has_no_orders_cards_or_installment() -> void:
	assert_eq(_data.first_order_day(), FIRST_ORDER_DAY)
	for day in range(1, FIRST_ORDER_DAY):
		assert_eq(_data.orders_offered_on(day).size(), 0, "Gün %d: sipariş yok" % day)
		for when in [EventDef.WHEN_MORNING, EventDef.WHEN_EVENING]:
			assert_eq(_data.events_at(day, when).size(), 0, "Gün %d: kart yok" % day)
		assert_false(_data.config.debt_installments.has(day), "Gün %d: taksit yok" % day)


func test_second_week_has_at_most_one_order_a_day() -> void:
	assert_eq(_data.config.orders_from_day, GENERATED_FROM)
	for day in range(FIRST_ORDER_DAY, GENERATED_FROM):
		assert_lte(_data.orders_offered_on(day).size(), 1, "Gün %d" % day)


func test_unconditional_cards_leave_room_to_play() -> void:
	# Koşulsuz kartların arasında en az iki gün olur.
	var days: Array[int] = []
	for event: EventDef in _data.events.values():
		if event.group == "" and event.day not in days:
			if event.requirements.is_met(StoryContext.new()):
				days.append(event.day)
	days.sort()
	assert_gt(days.size(), 3)
	for index in range(1, days.size()):
		assert_gte(days[index] - days[index - 1], 2, "Gün %d" % days[index])


func test_finals_are_off() -> void:
	assert_true(_data.config.story_enabled)
	var session := GameSession.new(1, _data)
	session.story.check(28, EventDef.WHEN_EVENING, session.story_context())
	assert_false(session.story.has_pending(), "Oyun 28. günde bitmez")


func test_orders_panel_tells_when_orders_start() -> void:
	var panel: OrdersPanel = preload("res://src/ui/hud/orders_panel.tscn").instantiate()
	add_child_autofree(panel)
	panel.bind(GameSession.new(1, _data))
	assert_string_contains((panel.get_node("%EmptyLabel") as Label).text, "8. günde")
