extends GutTest
## 4 haftalık hikayenin sonları (görev 5.1): 28. gün akşamı "final" grubundan, koşulu tutan en
## yüksek öncelikli tek son gelir.

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_data.config.story_enabled = true
	_data.config.story_finals_enabled = true
	_session = GameSession.new(3, _data)
	_session.story.pending.clear()


func _context(stage: int, originals: int, morale: float, flags: Array[StringName]) -> StoryContext:
	var context := StoryContext.new()
	context.stage = stage
	context.originals = originals
	context.morale = morale
	context.flags = flags
	context.money = 100000
	return context


func _final_events() -> Array[StringName]:
	var ids: Array[StringName] = []
	for event in _session.story.pending:
		if event.group == "final":
			ids.append(event.id)
	return ids


func test_story_data_valid() -> void:
	assert_eq(_data.errors, [] as Array[String], "\n".join(_data.errors))
	for ending_id in [&"imparator", &"babanin_mirasi", &"gizli_son", &"sold", &"bankrupt"]:
		assert_has(_data.endings, ending_id)


func test_secret_ending_needs_everything() -> void:
	var flags: Array[StringName] = [&"sir_cozuldu"]
	_session.story.check(28, EventDef.WHEN_EVENING, _context(4, 4, 70.0, flags))
	assert_eq(_final_events(), [&"day28_evening_final_secret"] as Array[StringName])


func test_empire_when_team_is_gone() -> void:
	var flags: Array[StringName] = []
	_session.story.check(28, EventDef.WHEN_EVENING, _context(5, 0, 50.0, flags))
	assert_eq(_final_events(), [&"day28_evening_final_empire"] as Array[StringName])


func test_legacy_is_the_default() -> void:
	var flags: Array[StringName] = []
	_session.story.check(28, EventDef.WHEN_EVENING, _context(2, 4, 60.0, flags))
	assert_eq(_final_events(), [&"day28_evening_final_legacy"] as Array[StringName])


func test_secret_falls_back_without_flag() -> void:
	var flags: Array[StringName] = []
	_session.story.check(28, EventDef.WHEN_EVENING, _context(4, 4, 70.0, flags))
	assert_eq(_final_events(), [&"day28_evening_final_legacy"] as Array[StringName])


func test_final_choice_ends_game() -> void:
	var flags: Array[StringName] = []
	_session.story.check(28, EventDef.WHEN_EVENING, _context(2, 4, 60.0, flags))
	while _session.story.current().group != "final":
		_session.story.resolve_current(0)
	_session.choose(0)
	assert_true(_session.is_over)
	assert_eq(_session.ending_id, &"babanin_mirasi")


func test_uncle_second_offer_can_sell() -> void:
	var flags: Array[StringName] = []
	_session.story.check(31, EventDef.WHEN_MORNING, _context(1, 4, 50.0, flags))
	assert_eq(_session.story.current().id, &"day14_morning_uncle_again")
	_session.choose(0)
	assert_eq(_session.ending_id, &"sold")


func test_reputation_effect() -> void:
	var before := _session.economy.reputation
	var flags: Array[StringName] = []
	_session.story.check(27, EventDef.WHEN_MORNING, _context(1, 4, 50.0, flags))
	assert_eq(_session.story.current().id, &"day10_morning_fatma_design")
	_session.choose(0)
	assert_eq(_session.economy.reputation, before + 8)
	assert_true(_session.story.has_flag(&"fatma_tasarim"))
