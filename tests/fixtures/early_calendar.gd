extends RefCounted
## Test yardımcısı: ilk siparişleri ve ilk kartı oyunun başına çeker. Sipariş ya da kart
## akışını deneyen testler böylece ilk haftayı beklemez. Gerçek takvimi test_calendar.gd sınar.

const ORDERS: Dictionary[StringName, Array] = {
	&"day1_ahmet_bey": [1, 3],
	&"day1_kose_kafe": [1, 2],
	&"day2_okul_kantini": [2, 4],
}
const FIRST_CARD := &"day1_morning_intro"


static func load_data() -> GameData:
	var data := GameData.load_from(GameData.DEFAULT_ROOT)
	for order_id in ORDERS:
		data.orders[order_id].offer_day = ORDERS[order_id][0]
		data.orders[order_id].due_day = ORDERS[order_id][1]
	data.events[FIRST_CARD].day = 1
	return data
