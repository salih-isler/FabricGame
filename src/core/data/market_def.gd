class_name MarketDef
extends RefCounted
## Bir ihracat pazarı (data/markets/*.json; görev 4.4, 4.5). Fuara katılarak açılır.
## Fiyatlar pazarın parasıyla verilir; tahsilat nakliye süresi kadar sonra, o günün kuruyla ve
## gümrük düşülerek yapılır. Tahsilat riski ödemeyi geciktirebilir.

var id: StringName
var display_name: String
var unlock_stage: int
## Fuara katılım bedeli (₺).
var entry_cost: int
var currency: String
## 1 birim yabancı para kaç ₺ (başlangıç).
var start_rate: float
## Günlük kur dalgalanması (oran, ör. 0.02 = %2).
var volatility: float
## Gümrük ve vergiler, gelirden düşülen oran.
var customs: float
var shipping_days: int
## Ödemenin gecikme olasılığı.
var payment_risk: float
## Ödeme gecikirse ek gün.
var delay_days: int
## Haritadaki yeri (0–1 arası, harita çiziminde kullanılır).
var map_position: Vector2
## Ne ister (oyuncuya gösterilen kısa metin).
var wants: String


static func from_dict(data: Dictionary, reader: DataReader) -> MarketDef:
	var market := MarketDef.new()
	market.id = StringName(reader.read_string(data, "id"))
	market.display_name = reader.read_string(data, "name")
	market.unlock_stage = reader.read_int(data, "unlock_stage", 1, 10)
	market.entry_cost = reader.read_int(data, "entry_cost", 0, 100000000)
	market.currency = reader.read_string(data, "currency")
	market.start_rate = reader.read_float(data, "rate", 0.001, 100000.0)
	market.volatility = reader.read_float(data, "volatility", 0.0, 0.5)
	market.customs = reader.read_float(data, "customs", 0.0, 0.9)
	market.shipping_days = reader.read_int(data, "shipping_days", 0, 60)
	market.payment_risk = reader.read_float(data, "payment_risk", 0.0, 1.0)
	market.delay_days = reader.read_int(data, "delay_days", 0, 60)
	var pos := reader.read_array(data, "map_position")
	if pos.size() == 2:
		market.map_position = Vector2(float(pos[0]), float(pos[1]))
	market.wants = reader.read_string(data, "wants")
	return market
