extends SceneTree
## Geliştirici aracı: mantıklı bir oyuncuyla oyunu gün gün oynatıp her günün hesabını yazar
## (denge konuşmaları için). Başsız çalışır:
##   godot --headless --path . -s tools/sim/day_by_day.gd -- [tohum] [gün]
## Oyuncu: işçileri bilinen güçlü yanlarına koyar, kapasitesine sığan teklifleri alır, siparişler
## ve mağaza için üretir (mağaza hedefi müşteri ilgisine göre), yatırım yapmaz.

const WIP_PER_STATION := 2
## Mağaza için depoda + rafta tutulmak istenen adet (ürün başına, ilgi ağırlığı × bu).
const STORE_TARGET_PER_WEIGHT := 1
const LOW_CASH := 6000
const LOAN_AMOUNT := 10000


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_value := int(args[0]) if args.size() > 0 else 1
	var days := int(args[1]) if args.size() > 1 else 14
	var session := GameSession.new(seed_value)
	session.workers.assign(&"murat", &"cutting")
	session.workers.assign(&"fatma", &"sanding")
	session.workers.assign(&"emre", &"assembly")
	session.workers.assign(&"hasan_usta", &"painting")
	print(
		(
			"gün | üretim | mağaza satış (₺) | bulamayan | sipariş geliri | malzeme | maaş"
			+ " | taksit | kredi | günün sonucu | kasa | borç"
		)
	)
	for day in days:
		if session.is_over:
			break
		session.story.pending.clear()
		for offer in session.economy.offers.duplicate():
			if offer.due_day - session.time.day >= 2:
				session.economy.accept(offer.id)
		# Kasa azaldıysa malzeme alabilmek için kredi çeker.
		if session.economy.money < LOW_CASH:
			session.take_loan(LOAN_AMOUNT)
		var made_before := _made(session)
		session.start_day()
		while session.time.phase == TimeSystem.Phase.WORKDAY and not session.is_over:
			if session.time.minute_of_day % 20 == 0:
				_release(session)
			session.tick_minute()
		var r := session.last_report
		print(
			(
				"%2d | %2d | %s (%s) | %s | %s | %s | %s | %s | %s | %s | %s | %s"
				% [
					r.day,
					_made(session) - made_before,
					_counts(session, r.retail_sold),
					UiFormat.money(r.retail_income),
					_counts(session, r.retail_missed),
					UiFormat.money(r.income),
					UiFormat.money(r.materials),
					UiFormat.money(r.wages),
					UiFormat.money(r.installment) if r.installment > 0 else "-",
					_loan_text(r),
					UiFormat.signed_money(r.net()),
					UiFormat.money(r.money_end),
					UiFormat.money(session.bank.debt()),
				]
			)
		)
		if session.is_over:
			print("OYUN BİTTİ: ", session.ending_id)
			break
		session.story.pending.clear()
		session.advance_day()
	quit()


## Siparişlerin ihtiyacı + mağaza hedefi kadar ürün olsun; üretimdeki iş sınırını aşma.
func _release(session: GameSession) -> void:
	var limit := session.production.stations.size() * WIP_PER_STATION
	var wanted := session.retail.wanted_products(session.facility.stage)
	for product_id in IdSort.sorted(wanted.keys()):
		var target := (
			session.economy.demand_for(product_id) + wanted[product_id] * STORE_TARGET_PER_WEIGHT
		)
		var have := (
			session.production.finished_count(product_id)
			+ session.production.in_production_count(product_id)
			+ session.retail.shelf_count(product_id)
			+ session.retail.carrier_load.count(product_id)
		)
		while have < target and _wip(session) < limit and session.can_release(product_id):
			session.release_product(product_id)
			have += 1


func _loan_text(r: DayReport) -> String:
	var parts: Array[String] = []
	if r.emergency_loan > 0:
		parts.append("acil +%s" % UiFormat.money(r.emergency_loan))
	if r.loan_payment > 0:
		parts.append("taksit -%s" % UiFormat.money(r.loan_payment))
	return ", ".join(parts) if not parts.is_empty() else "-"


func _wip(session: GameSession) -> int:
	var total := 0
	for station in session.production.stations.values():
		total += station.queue.size() + (1 if station.current != null else 0)
	return total


## Bugüne kadar biten (sağlam) ürün.
func _made(session: GameSession) -> int:
	return (
		session.production._next_job_id
		- 1
		- session.production.jobs_in_progress()
		- session.production.rejected.size()
	)


func _counts(session: GameSession, counts: Dictionary) -> String:
	if counts.is_empty():
		return "-"
	var parts: Array[String] = []
	for product_id in IdSort.sorted(counts.keys()):
		parts.append("%d %s" % [counts[product_id], session.data.products[product_id].display_name])
	return ", ".join(parts)
