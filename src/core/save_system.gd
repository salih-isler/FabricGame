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
		},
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
		},
		"facility": _facility_to_dict(session.facility),
		"production": _production_to_dict(production),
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

	var time_data: Dictionary = save.get("time", {})
	session.time.day = int(time_data.get("day", 1))
	session.time.minute_of_day = int(time_data.get("minute", session.time.work_start))
	session.time.phase = int(time_data.get("phase", TimeSystem.Phase.MORNING)) as TimeSystem.Phase
	session.time.speed = int(time_data.get("speed", 1))

	_load_economy(session, save.get("economy", {}))
	_load_facility(session, save.get("facility", {}))
	_load_production(session, save.get("production", {}))
	_load_workers(session, save.get("workers", {}))
	_load_knowledge(session, save.get("knowledge", {}))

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
			"progress": station.progress,
			"busy_minutes": station.busy_minutes,
			"downtime_left": station.downtime_left,
		}
	return {
		"next_job_id": production._next_job_id,
		"stations": stations,
		"finished": production.finished.map(_job_to_dict),
		"rejected": production.rejected.map(_job_to_dict),
	}


static func _workers_to_dict(workers: WorkerSystem) -> Dictionary:
	var result := {}
	for worker in workers.worker_list():
		result[String(worker.id())] = {
			"station": String(worker.station_id),
			"fatigue": worker.fatigue,
			"morale": worker.morale,
			"break_left": worker.break_left,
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


static func _load_economy(session: GameSession, raw: Dictionary) -> void:
	var economy := session.economy
	var orders := session.data.orders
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
		state.progress = float(saved.get("progress", 0.0))
		state.busy_minutes = int(saved.get("busy_minutes", 0))
		state.downtime_left = int(saved.get("downtime_left", 0))
	production.finished = _load_jobs(products, raw.get("finished", []))
	production.rejected = _load_jobs(products, raw.get("rejected", []))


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
