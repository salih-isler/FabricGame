class_name CandidateDef
extends RefCounted
## Bir iş başvurusu (data/candidates/*.json): mavi yaka işçi ya da beyaz yaka yönetici.
## Özgeçmiş her şeyi söylemez, abartılı olabilir; referans araması gerçeği açar.

const ROLE_WORKER := &"worker"

var id: StringName
## İşçi olarak çalıştığında kullanılan tanım (ad, yaş, gizli değerler, görünüm).
var worker: WorkerDef
## &"worker" ya da yönetici sınıfı kimliği (data/manager_classes).
var role: StringName
var available_day: int
var stage: int
## Bu kadar gün içinde teklif verilmezse aday rakibe gider.
var patience_days: int
var expected_wage: int
## İstediği yan haklar (data/perks kimlikleri).
var perks: Array[StringName] = []
var education: String
var history: Array[String] = []
## Özgeçmişteki iddia (abartılı olabilir).
var claim: String
## Referans aranınca öğrenilen gerçek.
var reference_truth: String
## Yöneticiyse sınıf etkisinin gücü (1.0 = olağan).
var manager_strength: float = 1.0
## Gizli huyları (sert, kayırmacı, dürüst olmayan...); çalışırken ortaya çıkar.
var hidden_traits: Array[String] = []


static func from_dict(data: Dictionary, reader: DataReader) -> CandidateDef:
	var candidate := CandidateDef.new()
	candidate.id = StringName(reader.read_string(data, "id"))
	candidate.worker = WorkerDef.from_dict(data, reader)
	candidate.role = StringName(reader.read_string(data, "role"))
	candidate.available_day = reader.read_int(data, "available_day", 1, 1000)
	candidate.stage = reader.read_int(data, "stage", 1, 10) if data.has("stage") else 1
	candidate.patience_days = reader.read_int(data, "patience_days", 1, 100)
	candidate.expected_wage = reader.read_int(data, "expected_wage", 0, 1000000)
	for perk in reader.read_string_array(data, "perks"):
		candidate.perks.append(StringName(perk))
	var cv := reader.read_dict(data, "cv")
	candidate.education = reader.read_string(cv, "education")
	candidate.history = reader.read_string_array(cv, "history")
	candidate.claim = reader.read_string(cv, "claim")
	candidate.reference_truth = reader.read_string(data, "reference_truth")
	if data.has("manager_strength"):
		candidate.manager_strength = reader.read_float(data, "manager_strength", 0.1, 3.0)
	candidate.hidden_traits = reader.read_string_array(data, "hidden_traits")
	return candidate


func is_manager() -> bool:
	return role != ROLE_WORKER


func deadline_day() -> int:
	return available_day + patience_days
