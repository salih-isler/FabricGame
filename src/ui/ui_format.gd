class_name UiFormat
extends RefCounted
## Arayüzde sayıları biçimlendirme yardımcıları.

const CURRENCY := "₺"


## 12500 → "₺12.500", -3000 → "-₺3.000"
static func money(amount: int) -> String:
	var sign := "-" if amount < 0 else ""
	return sign + CURRENCY + thousands(absi(amount))


## Binlik ayırıcıyla yazar: 1234567 → "1.234.567"
static func thousands(value: int) -> String:
	var digits := str(absi(value))
	var parts: PackedStringArray = []
	while digits.length() > 3:
		parts.insert(0, digits.substr(digits.length() - 3))
		digits = digits.substr(0, digits.length() - 3)
	parts.insert(0, digits)
	return ("-" if value < 0 else "") + ".".join(parts)


## Gelir/gider satırı için işaretli tutar: +₺1.000 / -₺500
static func signed_money(amount: int) -> String:
	return ("+" if amount > 0 else "") + money(amount)
