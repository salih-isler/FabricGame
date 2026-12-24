class_name StoryRequirements
extends RefCounted
## Bir olayın ya da seçeneğin koşulları (hepsi isteğe bağlı):
##   flag / not_flag   hikaye bayrağı var / yok
##   min_rejected      toplam hatalı ürün en az
##   max_rejected      toplam hatalı ürün en çok
##   min_money         kasa en az

var flag: StringName = &""
var not_flag: StringName = &""
var min_rejected: int = -1
var max_rejected: int = -1
var min_money: int = -2147483648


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
	return requirements


## flags: hikaye bayrakları; rejected: toplam hatalı ürün; money: kasa.
func is_met(flags: Array[StringName], rejected: int, money: int) -> bool:
	if flag != &"" and flag not in flags:
		return false
	if not_flag != &"" and not_flag in flags:
		return false
	if min_rejected >= 0 and rejected < min_rejected:
		return false
	if max_rejected >= 0 and rejected > max_rejected:
		return false
	return money >= min_money
