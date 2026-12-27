class_name SaveSystem
extends RefCounted
## Oyunu JSON olarak kaydeder ve yükler (görev 2.7). Bütün durum yazılır: saat, kasa,
## siparişler, üretim kuyrukları, işçiler, tahminler, etkiler, hikaye ve rastgele sayı
## üreticilerinin iç durumu. Böylece yüklenen oyun kaldığı yerden aynı şekilde sürer.
## Sürüm numarası, ileride biçim değişirse eski kayıtları tanımak içindir.

const VERSION := 1
const DEFAULT_PATH := "user://savegame.json"


static func has_save(path: String = DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path)


static func delete_save(path: String = DEFAULT_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func save(session: GameSession, path: String = DEFAULT_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Kayıt yazılamadı: %s" % path)
		return false
	file.store_string(JSON.stringify(to_dict(session), "\t"))
	return true


## Kaydı okur; bozuksa ya da sürümü tanınmıyorsa null döner.
static func load_session(path: String = DEFAULT_PATH, data: GameData = null) -> GameSession:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("Kayıt bozuk: %s" % path)
		return null
	return from_dict(json.data, data)


static func to_dict(session: GameSession) -> Dictionary:
	var time := session.time
	var economy := session.economy
	var production := session.production
	return {
		"version": VERSION,
		"seed": session.seed_value,
		"rng":
		{
			"session": str(session.rng.state),
			"production": str(production.rng.state),
			"knowledge": str(session.knowledge.rng.state),
			"hiring": str(session.hiring.rng.state),
			"economy": str(session.economy.rng.state),
			"retail": str(session.retail.rng.state),
		},
		"retail": _retail_to_dict(session.retail),
		"loans":
		session.bank.loans.map(func(loan: BankSystem.Loan) -> Dictionary: return loan.to_dict()),
		"time":
		{
			"day": time.day,
			"minute": time.minute_of_day,
			"phase": time.phase,
			"speed": time.speed,
		},
		"economy":
		{
			"money": economy.money,
			"offers": _ids(economy.offers),
			"accepted": economy.accepted.map(_order_to_dict),
			"completed": economy.completed.map(_order_to_dict),
			"failed": economy.failed.map(_order_to_dict),
			"materials_today": economy._materials_today,
			"investments_today": economy._investments_today,
			"other_today": economy._other_today,
			"rejected_seen": economy._rejected_seen,
			"generated": _generated_orders(economy),
			"rates": _rates_to_dict(economy.rates),
			"open_markets": _strings(economy.open_markets),
			"receivables": economy.receivables.map(_receivable_to_dict),
			"reputation": economy.reputation,
		},
		"facility": _facility_to_dict(session.facility),
		"production": _production_to_dict(production),
		"people": _people_to_dict(session),
		"workers": _workers_to_dict(session.workers),
		"knowledge": _knowledge_to_dict(session.knowledge),
		"effects": session.effects.effects.map(_effect_to_dict),
		"story":
		{
			"flags": session.story.flags.map(func(f: StringName) -> String: return String(f)),
			"seen": session.story.seen.map(func(f: StringName) -> String: return String(f)),
			"pending": _ids(session.story.pending),
		},
		"owned_upgrades":
		session.owned_upgrades.map(func(u: StringName) -> String: return String(u)),
		"is_over": session.is_over,
		"ending": String(session.ending_id),
	}


static func from_dict(save: Dictionary, data: GameData = null) -> GameSession:
	if int(save.get("version", 0)) != VERSION:
		push_warning("Kayıt sürümü tanınmıyor: %s" % save.get("version"))
		return null
	var session := GameSession.new(int(save.get("seed", 0)), data)
	data = session.data
	var rng: Dictionary = save.get("rng", {})
	session.rng.state = int(rng.get("session", "0"))
	session.production.rng.state = int(rng.get("production", "0"))
	session.knowledge.rng.state = int(rng.get("knowledge", "0"))
	session.hiring.rng.state = int(rng.get("hiring", str(session.hiring.rng.state)))
	session.economy.rng.state = int(rng.get("economy", str(session.economy.rng.state)))
	session.retail.rng.state = int(rng.get("retail", str(session.retail.rng.state)))

	var time_data: Dictionary = save.get("time", {})
	session.time.day = int(time_data.get("day", 1))
	session.time.minute_of_day = int(time_data.get("minute", session.time.work_start))
	session.time.phase = int(time_data.get("phase", TimeSystem.Phase.MORNING)) as TimeSystem.Phase
	session.time.speed = int(time_data.get("speed", 1))

	_load_economy(session, save.get("economy", {}))
	_load_facility(session, save.get("facility", {}))
	_load_production(session, save.get("production", {}))
	_load_people(session, save.get("people", {}))
	_load_workers(session, save.get("workers", {}))
	_load_transport(session, save.get("production", {}).get("transport", []))
	_load_knowledge(session, save.get("knowledge", {}))
	_load_retail(session.retail, save.get("retail", {}))
	session.bank.loans.clear()
	for raw in save.get("loans", []):
		session.bank.loans.append(BankSystem.Loan.from_dict(raw))

	session.effects.effects.clear()
	for raw in save.get("effects", []):
		var reader := DataReader.new("kayıt")
		session.effects.effects.append(ActiveEffect.from_dict(raw, reader))

	var story: Dictionary = save.get("story", {})
	session.story.flags.assign(
		story.get("flags", []).map(func(f: String) -> StringName: return StringName(f))
	)
	session.story.seen.assign(
		story.get("seen", []).map(func(f: String) -> StringName: return StringName(f))
	)
	session.story.pending.clear()
	for event_id in story.get("pending", []):
		if data.events.has(StringName(event_id)):
			session.story.pending.append(data.events[StringName(event_id)])

	session.owned_upgrades.assign(
		save.get("owned_upgrades", []).map(func(u: String) -> StringName: return StringName(u))
	)
	session.refresh_capacities()
	session.is_over = save.get("is_over", false) == true
	session.ending_id = StringName(save.get("ending", ""))
	return session


static func _retail_to_dict(retail: RetailSystem) -> Dictionary:
	return {
		"shelf": _counts_to_dict(retail.shelf),
		"carrier_phase": retail.carrier_phase,
		"carrier_minutes_left": retail.carrier_minutes_left,
		"carrier_load": _strings(retail.carrier_load),
		"sold_today": _counts_to_dict(retail.sold_today),
		"missed_today": _counts_to_dict(retail.missed_today),
		"income_today": retail.income_today,
		"salesperson": retail.has_salesperson,
	}


static func _load_retail(retail: RetailSystem, raw: Dictionary) -> void:
	_counts_from_dict(retail.shelf, raw.get("shelf", {}))
	retail.carrier_phase = int(raw.get("carrier_phase", 0)) as RetailSystem.CarrierPhase
	retail.carrier_minutes_left = int(raw.get("carrier_minutes_left", 0))
	retail.carrier_load.assign(
		raw.get("carrier_load", []).map(func(p: String) -> StringName: return StringName(p))
	)
	_counts_from_dict(retail.sold_today, raw.get("sold_today", {}))
	_counts_from_dict(retail.missed_today, raw.get("missed_today", {}))
	retail.income_today = int(raw.get("income_today", 0))
	retail.has_salesperson = raw.get("salesperson", false) == true


static func _counts_to_dict(counts: Dictionary) -> Dictionary:
	var result := {}
	for key in counts:
		result[String(key)] = counts[key]
	return result


static func _counts_from_dict(target: Dictionary, raw: Dictionary) -> void:
	target.clear()
	for key in raw:
		target[StringName(key)] = int(raw[key])


static func _ids(items: Array) -> Array:
	return items.map(func(item: Variant) -> String: return String(item.id))


static func _order_to_dict(order: OrderState) -> Dictionary:
	return {"id": String(order.id()), "delivered": order.delivered}


static func _job_to_dict(job: ProductionJob) -> Dictionary:
	if job == null:
		return {}
	return {
		"id": job.id,
		"product": String(job.product.id),
		"step": job.step_index,
		"defects": job.defects.map(_defect_to_dict),
	}


static func _defect_to_dict(defect: ProductDefect) -> Dictionary:
	return {
		"station": String(defect.station_id),
		"description": defect.description,
		"worker": String(defect.worker_id),
	}


static func _facility_to_dict(facility: FacilitySystem) -> Dictionary:
	return {
		"stage": facility.stage,
		"grid": [facility.grid_size.x, facility.grid_size.y],
		"placements": facility.placements.map(_placement_to_dict),
		"inventory": _strings(facility.inventory),
	}


static func _placement_to_dict(item: MachinePlacement) -> Dictionary:
	return {
		"id": String(item.instance_id),
		"type": String(item.type_id),
		"cell": [item.cell.x, item.cell.y],
	}


static func _load_facility(session: GameSession, raw: Dictionary) -> void:
	var facility := session.facility
	facility.stage = int(raw.get("stage", 1))
	var grid: Array = raw.get("grid", [facility.grid_size.x, facility.grid_size.y])
	facility.grid_size = Vector2i(int(grid[0]), int(grid[1]))
	facility.inventory.assign(
		raw.get("inventory", []).map(func(t: String) -> StringName: return StringName(t))
	)
	for saved in raw.get("placements", []):
		var cell: Array = saved.get("cell", [0, 0])
		facility.restore(
			StringName(saved.get("id", "")),
			StringName(saved.get("type", "")),
			Vector2i(int(cell[0]), int(cell[1]))
		)


static func _production_to_dict(production: ProductionSystem) -> Dictionary:
	var stations := {}
	for station_id in production.stations:
		var station := production.stations[station_id]
		stations[String(station_id)] = {
			"queue": station.queue.map(_job_to_dict),
			"current": _job_to_dict(station.current),
			"outbox": station.outbox.map(_job_to_dict),
			"progress": station.progress,
			"busy_minutes": station.busy_minutes,
			"downtime_left": station.downtime_left,
		}
	return {
		"next_job_id": production._next_job_id,
		"stations": stations,
		"finished": production.finished.map(_job_to_dict),
		"rejected": production.rejected.map(_job_to_dict),
		"transport": production.transport.tasks.values().map(_task_to_dict),
	}


## Taşınan ürün yalnız burada yazılır; henüz alınmamış ürün çıkışta kayıtlıdır (job_id).
static func _task_to_dict(task: TransportTask) -> Dictionary:
	var carried := task.leg == TransportTask.Leg.TO_TARGET
	return {
		"worker": String(task.worker_id),
		"from": String(task.from_station),
		"leg": task.leg,
		"minutes_left": task.minutes_left,
		"job_id": task.job.id,
		"job": _job_to_dict(task.job) if carried else {},
		"target": String(task.job.target_station) if carried else "",
	}


static func _strings(items: Array) -> Array:
	return items.map(func(item: Variant) -> String: return String(item))


static func _manager_to_dict(manager: ManagerState) -> Dictionary:
	return {
		"id": String(manager.id()),
		"wage": manager.wage,
		"perks": _strings(manager.perks),
		"hired_day": manager.hired_day,
		"days_worked": manager.days_worked,
	}


static func _people_to_dict(session: GameSession) -> Dictionary:
	var hired: Array = []
	var removed: Array = []
	for worker in session.workers.worker_list():
		if not worker.original:
			hired.append({"id": String(worker.id())})
	for worker_id in session.data.workers:
		if not session.workers.workers.has(worker_id):
			removed.append(String(worker_id))
	var ranges := {}
	for candidate_id in session.hiring.interview_ranges:
		var found := session.hiring.interview_ranges[candidate_id]
		ranges[String(candidate_id)] = [found.x, found.y]
	return {
		"hired": hired,
		"removed": removed,
		"managers": session.managers.managers.map(_manager_to_dict),
		"referenced": _strings(session.hiring.referenced),
		"interviewed": _strings(session.hiring.interviewed),
		"countered": _strings(session.hiring.countered),
		"closed": _strings(session.hiring.closed),
		"interview_ranges": ranges,
	}


static func _load_people(session: GameSession, raw: Dictionary) -> void:
	var data := session.data
	for worker_id in raw.get("removed", []):
		session.workers.remove_worker(StringName(worker_id))
	for saved in raw.get("hired", []):
		var candidate_id := StringName(saved.get("id", ""))
		if data.candidates.has(candidate_id):
			var empty: Array[StringName] = []
			var worker := session.workers.add_worker(data.candidates[candidate_id].worker, 0, empty)
			session.knowledge.add_worker(worker)
	for saved in raw.get("managers", []):
		var candidate_id := StringName(saved.get("id", ""))
		if not data.candidates.has(candidate_id):
			continue
		var candidate := data.candidates[candidate_id]
		if not data.manager_classes.has(candidate.role):
			continue
		var perks: Array[StringName] = []
		perks.assign(
			saved.get("perks", []).map(func(perk: String) -> StringName: return StringName(perk))
		)
		var manager := session.managers.hire(
			candidate,
			data.manager_classes[candidate.role],
			int(saved.get("wage", 0)),
			int(saved.get("hired_day", 1)),
			perks
		)
		manager.days_worked = int(saved.get("days_worked", 0))
	var hiring := session.hiring
	hiring.referenced.assign(
		raw.get("referenced", []).map(func(i: String) -> StringName: return StringName(i))
	)
	hiring.interviewed.assign(
		raw.get("interviewed", []).map(func(i: String) -> StringName: return StringName(i))
	)
	hiring.countered.assign(
		raw.get("countered", []).map(func(i: String) -> StringName: return StringName(i))
	)
	hiring.closed.assign(
		raw.get("closed", []).map(func(i: String) -> StringName: return StringName(i))
	)
	var ranges: Dictionary = raw.get("interview_ranges", {})
	for candidate_id in ranges:
		hiring.interview_ranges[StringName(candidate_id)] = Vector2i(
			int(ranges[candidate_id][0]), int(ranges[candidate_id][1])
		)
	session._refresh_observation()


static func _workers_to_dict(workers: WorkerSystem) -> Dictionary:
	var result := {}
	for worker in workers.worker_list():
		result[String(worker.id())] = {
			"station": String(worker.station_id),
			"fatigue": worker.fatigue,
			"morale": worker.morale,
			"break_left": worker.break_left,
			"wage": worker.wage,
			"perks": worker.perks.map(func(perk: StringName) -> String: return String(perk)),
			"worked_today": worker.worked_today,
			"experience_days": worker.experience_days,
		}
	return result


static func _knowledge_to_dict(knowledge: KnowledgeSystem) -> Dictionary:
	var estimates := {}
	for worker_id in knowledge.estimates:
		var per_stat := {}
		for stat in knowledge.estimates[worker_id]:
			var estimate: StatEstimate = knowledge.estimates[worker_id][stat]
			per_stat[String(stat)] = {
				"known": estimate.known,
				"low": estimate.low,
				"high": estimate.high,
				"observed": estimate.observed,
				"next": estimate.next_shrink_at,
			}
		estimates[String(worker_id)] = per_stat
	return {"multiplier": knowledge.observation_multiplier, "estimates": estimates}


static func _effect_to_dict(effect: ActiveEffect) -> Dictionary:
	return {
		"id": String(effect.id),
		"title": effect.title,
		"target": "all" if effect.target == &"" else String(effect.target),
		"days": effect.days_left,
		"speed": effect.speed_multiplier,
		"defect": effect.defect_multiplier,
		"fatigue": effect.fatigue_multiplier,
		"morale_per_day": effect.morale_per_day,
	}


static func _generated_orders(economy: EconomySystem) -> Array:
	var result: Array = []
	for order_id in economy.known_orders:
		var order := economy.known_orders[order_id]
		if order.generated:
			result.append(order.to_dict())
	return result


static func _rates_to_dict(rates: Dictionary) -> Dictionary:
	var result := {}
	for market_id in rates:
		result[String(market_id)] = rates[market_id]
	return result


static func _receivable_to_dict(receivable: EconomySystem.Receivable) -> Dictionary:
	return {
		"customer": receivable.customer,
		"market": String(receivable.market_id),
		"amount": receivable.foreign_amount,
		"due": receivable.due_day,
	}


static func _load_economy(session: GameSession, raw: Dictionary) -> void:
	var economy := session.economy
	for saved in raw.get("generated", []):
		var order := OrderDef.from_saved(saved)
		economy.known_orders[order.id] = order
	var orders := economy.known_orders
	var rates: Dictionary = raw.get("rates", {})
	for market_id in rates:
		economy.rates[StringName(market_id)] = float(rates[market_id])
	economy.open_markets.assign(
		raw.get("open_markets", []).map(func(m: String) -> StringName: return StringName(m))
	)
	economy.receivables.clear()
	for saved in raw.get("receivables", []):
		var receivable := EconomySystem.Receivable.new()
		receivable.customer = String(saved.get("customer", ""))
		receivable.market_id = StringName(saved.get("market", ""))
		receivable.foreign_amount = float(saved.get("amount", 0.0))
		receivable.due_day = int(saved.get("due", 0))
		economy.receivables.append(receivable)
	economy.reputation = int(raw.get("reputation", 50))
	economy.money = int(raw.get("money", economy.money))
	economy.offers.clear()
	for order_id in raw.get("offers", []):
		if orders.has(StringName(order_id)):
			economy.offers.append(orders[StringName(order_id)])
	economy.accepted.assign(_load_orders(orders, raw.get("accepted", [])))
	economy.completed.assign(_load_orders(orders, raw.get("completed", [])))
	economy.failed.assign(_load_orders(orders, raw.get("failed", [])))
	economy._materials_today = int(raw.get("materials_today", 0))
	economy._investments_today = int(raw.get("investments_today", 0))
	economy._other_today = int(raw.get("other_today", 0))
	economy._rejected_seen = int(raw.get("rejected_seen", 0))


static func _load_orders(orders: Dictionary, raw_list: Array) -> Array[OrderState]:
	var result: Array[OrderState] = []
	for raw in raw_list:
		var order_id := StringName(raw.get("id", ""))
		if not orders.has(order_id):
			continue
		var state := OrderState.new(orders[order_id])
		state.delivered = int(raw.get("delivered", 0))
		result.append(state)
	return result


static func _load_job(products: Dictionary, raw: Dictionary) -> ProductionJob:
	if raw.is_empty() or not products.has(StringName(raw.get("product", ""))):
		return null
	var job := ProductionJob.new(int(raw.get("id", 0)), products[StringName(raw.product)])
	job.step_index = int(raw.get("step", 0))
	for raw_defect in raw.get("defects", []):
		job.defects.append(
			ProductDefect.new(
				StringName(raw_defect.get("station", "")),
				String(raw_defect.get("description", "")),
				StringName(raw_defect.get("worker", ""))
			)
		)
	return job


static func _load_jobs(products: Dictionary, raw_list: Array) -> Array[ProductionJob]:
	var result: Array[ProductionJob] = []
	for raw in raw_list:
		var job := _load_job(products, raw)
		if job != null:
			result.append(job)
	return result


static func _load_production(session: GameSession, raw: Dictionary) -> void:
	var production := session.production
	var products := session.data.products
	production._next_job_id = int(raw.get("next_job_id", 1))
	var stations: Dictionary = raw.get("stations", {})
	for station_id in stations:
		if not production.stations.has(StringName(station_id)):
			continue
		var state := production.stations[StringName(station_id)]
		var saved: Dictionary = stations[station_id]
		state.queue = _load_jobs(products, saved.get("queue", []))
		state.current = _load_job(products, saved.get("current", {}))
		state.outbox = _load_jobs(products, saved.get("outbox", []))
		state.progress = float(saved.get("progress", 0.0))
		state.busy_minutes = int(saved.get("busy_minutes", 0))
		state.downtime_left = int(saved.get("downtime_left", 0))
	production.finished = _load_jobs(products, raw.get("finished", []))
	production.rejected = _load_jobs(products, raw.get("rejected", []))


static func _load_transport(session: GameSession, raw_list: Array) -> void:
	var production := session.production
	for raw in raw_list:
		var worker_id := StringName(raw.get("worker", ""))
		var from := StringName(raw.get("from", ""))
		if not session.workers.workers.has(worker_id) or not production.stations.has(from):
			continue
		var job := _load_job(session.data.products, raw.get("job", {}))
		var leg := int(raw.get("leg", 0)) as TransportTask.Leg
		match leg:
			TransportTask.Leg.TO_PICKUP:
				for waiting in production.stations[from].outbox:
					if waiting.id == int(raw.get("job_id", 0)):
						job = waiting
			TransportTask.Leg.TO_TARGET:
				if job != null:
					job.target_station = StringName(raw.get("target", ""))
					production.in_transit.append(job)
			TransportTask.Leg.RETURN:
				job = ProductionJob.new(int(raw.get("job_id", 0)), null)
		if job == null:
			continue
		var task := TransportTask.new(worker_id, job, from)
		task.leg = leg
		task.minutes_left = int(raw.get("minutes_left", 1))
		production.transport.restore(task)
	for station_id in production.stations:
		production.refresh_output(station_id)


static func _load_workers(session: GameSession, raw: Dictionary) -> void:
	for worker_id in raw:
		if not session.workers.workers.has(StringName(worker_id)):
			continue
		var worker := session.workers.workers[StringName(worker_id)]
		var saved: Dictionary = raw[worker_id]
		var station_id := StringName(saved.get("station", ""))
		worker.station_id = station_id if session.production.stations.has(station_id) else &""
		worker.fatigue = float(saved.get("fatigue", 0.0))
		worker.morale = float(saved.get("morale", worker.morale))
		worker.break_left = int(saved.get("break_left", 0))
		worker.worked_today = int(saved.get("worked_today", 0))
		worker.experience_days = int(saved.get("experience_days", 0))
		worker.wage = int(saved.get("wage", worker.wage))
		worker.perks.assign(
			saved.get("perks", []).map(func(perk: String) -> StringName: return StringName(perk))
		)
	session.workers.restore_slots()


static func _load_knowledge(session: GameSession, raw: Dictionary) -> void:
	var knowledge := session.knowledge
	knowledge.observation_multiplier = float(raw.get("multiplier", 1.0))
	var estimates: Dictionary = raw.get("estimates", {})
	for worker_id in estimates:
		if not knowledge.estimates.has(StringName(worker_id)):
			continue
		for stat in estimates[worker_id]:
			var target: StatEstimate = knowledge.estimates[StringName(worker_id)].get(
				StringName(stat)
			)
			if target == null:
				continue
			var saved: Dictionary = estimates[worker_id][stat]
			target.known = saved.get("known", false) == true
			target.low = int(saved.get("low", 0))
			target.high = int(saved.get("high", 100))
			target.observed = float(saved.get("observed", 0.0))
			target.next_shrink_at = float(saved.get("next", 0.0))
