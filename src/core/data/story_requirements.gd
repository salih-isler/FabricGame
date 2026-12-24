class_name StoryRequirements
extends RefCounted
## Bir olayın, seçeneğin ya da siparişin koşulları (hepsi isteğe bağlı):
##   flag / not_flag              hikaye bayrağı var / yok
##   min_rejected / max_rejected  toplam hatalı ürün
##   min_money                    kasa en az
##   min_stage / max_stage        büyüme aşaması
##   min_originals / max_originals ilk ekipten hâlâ çalışan sayısı
##   min_morale                   işçilerin ortalama morali
##   min_reputation               itibar en az

var flag: StringName = &""
var not_flag: StringName = &""
var min_rejected: int = -1
var max_rejected: int = -1
var min_money: int = -2147483648
var min_stage: int = 0
var max_stage: int = 100
var min_originals: int = -1
var max_originals: int = 1000
var min_morale: float = -1.0
var min_reputation: int = -1


static func from_dict(data: Dictionary, reader: DataReader) -> StoryRequirements:
	var requirements := StoryRequirements.new()
	if data.has("flag"):
		requirements.flag = StringName(reader.read_string(data, "flag"))
	if data.has("not_flag"):
		requirements.not_flag = StringName(reader.read_string(data, "not_flag"))
	if data.has("min_rejected"):
		requirements.min_rejected = reader.read_int(data, "min_rejected", 0, 100000)
	if data.has("max_rejected"):
		requirements.max_rejected = reader.read_int(data, "max_rejected", 0, 100000)
	if data.has("min_money"):
		requirements.min_money = reader.read_int(data, "min_money", -100000000, 100000000)
	if data.has("min_stage"):
		requirements.min_stage = reader.read_int(data, "min_stage", 1, 10)
	if data.has("max_stage"):
		requirements.max_stage = reader.read_int(data, "max_stage", 1, 10)
	if data.has("min_originals"):
		requirements.min_originals = reader.read_int(data, "min_originals", 0, 100)
	if data.has("max_originals"):
		requirements.max_originals = reader.read_int(data, "max_originals", 0, 100)
	if data.has("min_morale"):
		requirements.min_morale = reader.read_float(data, "min_morale", 0.0, 100.0)
	if data.has("min_reputation"):
		requirements.min_reputation = reader.read_int(data, "min_reputation", 0, 100)
	return requirements


func is_met(context: StoryContext) -> bool:
	var flags_ok := (
		(flag == &"" or flag in context.flags)
		and (not_flag == &"" or not_flag not in context.flags)
	)
	var rejected_ok := (
		(min_rejected < 0 or context.rejected >= min_rejected)
		and (max_rejected < 0 or context.rejected <= max_rejected)
	)
	var growth_ok := (
		context.stage >= min_stage
		and context.stage <= max_stage
		and context.originals >= min_originals
		and context.originals <= max_originals
	)
	var mood_ok := (
		(min_morale < 0.0 or context.morale >= min_morale)
		and (min_reputation < 0 or context.reputation >= min_reputation)
	)
	return flags_ok and rejected_ok and growth_ok and mood_ok and context.money >= min_money
