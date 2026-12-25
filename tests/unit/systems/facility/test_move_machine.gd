extends GutTest
## Kurulu tezgahların yerini değiştirme.

var _data: GameData
var _session: GameSession


func before_each() -> void:
	_data = GameData.load_from(GameData.DEFAULT_ROOT)
	_session = GameSession.new(5, _data)


func test_move_to_free_cell() -> void:
	var target := _session.facility.free_cells()[0]
	var money := _session.economy.money
	var old := _session.facility.placement(&"cutting").cell
	watch_signals(_session.facility)
	assert_true(_session.move_machine(&"cutting", target))
	assert_eq(_session.facility.placement(&"cutting").cell, target)
	assert_true(_session.facility.is_cell_free(old), "Eski yeri boşalır")
	assert_eq(_session.economy.money, money, "Bedelsiz")
	assert_signal_emit_count(_session.facility, "machine_moved", 1)


func test_move_onto_other_machine_swaps() -> void:
	var a := _session.facility.placement(&"cutting").cell
	var b := _session.facility.placement(&"painting").cell
	assert_true(_session.move_machine(&"cutting", b))
	assert_eq(_session.facility.placement(&"cutting").cell, b)
	assert_eq(_session.facility.placement(&"painting").cell, a)


func test_cannot_move_onto_storage_or_outside() -> void:
	var before := _session.facility.placement(&"cutting").cell
	assert_false(_session.move_machine(&"cutting", _data.layout.output_cell))
	assert_false(_session.move_machine(&"cutting", Vector2i(-1, 0)))
	assert_false(_session.move_machine(&"yok", Vector2i(0, 0)))
	assert_eq(_session.facility.placement(&"cutting").cell, before)


func test_position_survives_save() -> void:
	var target := _session.facility.free_cells()[3]
	_session.move_machine(&"assembly", target)
	var loaded := SaveSystem.from_dict(
		JSON.parse_string(JSON.stringify(SaveSystem.to_dict(_session))), _data
	)
	assert_eq(loaded.facility.placement(&"assembly").cell, target)
	assert_eq(loaded.facility.placements.size(), _session.facility.placements.size())


func test_day_lasts_ten_to_fifteen_real_minutes() -> void:
	var minutes := _data.config.work_end - _data.config.work_start
	var real := minutes * _data.config.seconds_per_game_minute / 60.0
	assert_between(real, 10.0, 15.0)
