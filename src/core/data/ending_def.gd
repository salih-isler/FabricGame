class_name EndingDef
extends RefCounted
## Bir oyun sonu (data/endings/*.json): başlık, metin ve iyi mi kötü mü.

var id: StringName
var title: String
var text: String
## Kötü son mu (kırmızı), değil mi (sıcak renk)?
var is_bad: bool


static func from_dict(data: Dictionary, reader: DataReader) -> EndingDef:
	var ending := EndingDef.new()
	ending.id = StringName(reader.read_string(data, "id"))
	ending.title = reader.read_string(data, "title")
	ending.text = reader.read_string(data, "text")
	ending.is_bad = data.get("bad", false) == true
	return ending
