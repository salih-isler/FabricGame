class_name HiringSystem
extends RefCounted
## Başvurular ve işe alım (görev 4.2). Adaylar belirli günden ve aşamadan itibaren başvurur;
## sabrı tükenmeden teklif verilmezse rakibe gider. Referans aramak özgeçmişin arkasındaki
## gerçeği, görüşme hız değerinin kaba bir tahminini açar. Teklif:
##   maaş beklentinin %100'ü ya da üstü ve istenen yan hakların hepsi → kabul
##   maaş %115 ve üstü, en fazla bir yan hak eksik → kabul
##   maaş %90 ve üstü → pazarlık: aday beklediği teklifi ister (ikinci şans)
##   daha azı → ret, aday gider

signal candidate_changed(candidate_id: StringName)

enum Result { ACCEPTED, COUNTER, REJECTED, UNAVAILABLE }

const REFERENCE_COST := 300
const GENEROUS_RATIO := 1.15
const COUNTER_RATIO := 0.9
## Görüşmede açılan hız tahmininin genişliği.
const INTERVIEW_WIDTH := 30

var referenced: Array[StringName] = []
var interviewed: Array[StringName] = []
var countered: Array[StringName] = []
## Reddeden, rakibe giden ya da işe alınan adaylar artık listede görünmez.
var closed: Array[StringName] = []
## Görüşmede bulunan hız aralıkları: aday → Vector2i(alt, üst).
var interview_ranges: Dictionary[StringName, Vector2i] = {}
var rng := RandomNumberGenerator.new()
var _data: GameData


func _init(data: GameData, seed_value: int) -> void:
	_data = data
	rng.seed = seed_value


## O gün ve aşamada başvurusu açık adaylar.
func open_candidates(day: int, stage: int) -> Array[CandidateDef]:
	var result: Array[CandidateDef] = []
	for candidate in _data.candidate_list():
		if candidate.id in closed:
			continue
		if (
			day >= candidate.available_day
			and day <= candidate.deadline_day()
			and stage >= candidate.stage
		):
			result.append(candidate)
	return result


## Gün sonu: sabrı tükenen adaylar rakibe gider; adları döner.
func expire(day: int) -> Array[CandidateDef]:
	var gone: Array[CandidateDef] = []
	for candidate in _data.candidate_list():
		if (
			candidate.id not in closed
			and day >= candidate.deadline_day()
			and day >= candidate.available_day
		):
			closed.append(candidate.id)
			gone.append(candidate)
	return gone


func mark_referenced(candidate_id: StringName) -> void:
	if candidate_id not in referenced:
		referenced.append(candidate_id)
		candidate_changed.emit(candidate_id)


func interview(candidate_id: StringName) -> Vector2i:
	if interview_ranges.has(candidate_id):
		return interview_ranges[candidate_id]
	var truth := _data.candidates[candidate_id].worker.stat(&"speed")
	var low := clampi(truth - rng.randi_range(0, INTERVIEW_WIDTH), 0, 100 - INTERVIEW_WIDTH)
	low = mini(low, truth)
	var found := Vector2i(low, maxi(low + INTERVIEW_WIDTH, truth))
	interview_ranges[candidate_id] = found
	interviewed.append(candidate_id)
	candidate_changed.emit(candidate_id)
	return found


## Teklifin sonucu (işe alımı oturum yapar).
func evaluate_offer(candidate_id: StringName, wage: int, perks: Array[StringName]) -> Result:
	if not _data.candidates.has(candidate_id) or candidate_id in closed:
		return Result.UNAVAILABLE
	var candidate := _data.candidates[candidate_id]
	var ratio := float(wage) / float(maxi(candidate.expected_wage, 1))
	var missing := 0
	for perk in candidate.perks:
		if perk not in perks:
			missing += 1
	if ratio >= 1.0 and missing == 0:
		return Result.ACCEPTED
	if ratio >= GENEROUS_RATIO and missing <= 1:
		return Result.ACCEPTED
	if ratio >= COUNTER_RATIO and candidate_id not in countered:
		countered.append(candidate_id)
		candidate_changed.emit(candidate_id)
		return Result.COUNTER
	closed.append(candidate_id)
	candidate_changed.emit(candidate_id)
	return Result.REJECTED


func close(candidate_id: StringName) -> void:
	if candidate_id not in closed:
		closed.append(candidate_id)
		candidate_changed.emit(candidate_id)
