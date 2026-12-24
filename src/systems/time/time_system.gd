class_name TimeSystem
extends RefCounted
## Oyun günü, saati ve evresi. Gerçek zamanı bilmez; GameClock onu dakika adımlarıyla ilerletir.
## Evre sırası: sabah planı → iş günü → gün sonu → (sonraki gün) sabah planı.

signal minute_passed(minute_of_day: int)
signal phase_changed(phase: Phase)
signal day_started(day: int)
signal day_ended(day: int)
signal speed_changed(speed: int)

enum Phase { MORNING, WORKDAY, DAY_END }

const MINUTES_PER_HOUR := 60
const HOURS_PER_DAY := 24
const ALLOWED_SPEEDS: Array[int] = [0, 1, 2, 4]

var day: int = 1
var minute_of_day: int
var phase: Phase = Phase.MORNING
var speed: int = 1
var work_start: int
var work_end: int


func _init(
	p_work_start: int = 8 * MINUTES_PER_HOUR, p_work_end: int = 18 * MINUTES_PER_HOUR
) -> void:
	assert(p_work_start < p_work_end, "İş günü başlangıcı bitişten önce olmalı")
	work_start = p_work_start
	work_end = p_work_end
	minute_of_day = work_start


## Sabah planından iş gününe geçer. Yanlış evrede çağrılırsa hiçbir şey yapmaz.
func start_workday() -> bool:
	if phase != Phase.MORNING:
		return false
	_set_phase(Phase.WORKDAY)
	day_started.emit(day)
	return true


## İş günü sürerken bir dakika ilerletir. Mesai bitince gün sonuna geçer.
func advance_minute() -> bool:
	if phase != Phase.WORKDAY:
		return false
	minute_of_day += 1
	minute_passed.emit(minute_of_day)
	if minute_of_day >= work_end:
		_set_phase(Phase.DAY_END)
		day_ended.emit(day)
	return true


## Gün sonundan ertesi günün sabahına geçer.
func next_day() -> bool:
	if phase != Phase.DAY_END:
		return false
	day += 1
	minute_of_day = work_start
	_set_phase(Phase.MORNING)
	return true


func set_speed(value: int) -> bool:
	if value not in ALLOWED_SPEEDS:
		push_error("Geçersiz oyun hızı: %d" % value)
		return false
	if value != speed:
		speed = value
		speed_changed.emit(speed)
	return true


func is_running() -> bool:
	return phase == Phase.WORKDAY and speed > 0


## İş gününün ne kadarının geçtiği, 0 ile 1 arası.
func workday_progress() -> float:
	return clampf(float(minute_of_day - work_start) / float(work_end - work_start), 0.0, 1.0)


static func format_clock(minute: int) -> String:
	@warning_ignore("integer_division")
	var hours := (minute / MINUTES_PER_HOUR) % HOURS_PER_DAY
	return "%02d:%02d" % [hours, minute % MINUTES_PER_HOUR]


func _set_phase(value: Phase) -> void:
	phase = value
	phase_changed.emit(phase)
