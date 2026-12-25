class_name FacilitySystem
extends RefCounted
## Tesis (görev 3.1, 3.5): yerleştirilmiş makineler, atölye boyutu ve büyüme aşaması.
## Aynı türden birden fazla makine kurulabilir (ikinci hat); ilki türün adını, sonrakiler
## "_2", "_3" ekini alır. Makine yerleştirme ve genişletme kuralları burada denetlenir.

signal machine_placed(placement: MachinePlacement)
## Makinenin yeri değişti (yer değiştirmede iki makine için de yayılır).
signal machine_moved(placement: MachinePlacement)
signal expanded(stage: int, grid_size: Vector2i)
## Satın alınıp henüz yerleştirilmemiş makineler değişti.
signal inventory_changed

var placements: Array[MachinePlacement] = []
## Satın alınmış ama atölyeye konmamış makineler (tür id). Sağdaki slotta bekler.
var inventory: Array[StringName] = []
var grid_size: Vector2i
var stage: int = 1
var _data: GameData


func _init(data: GameData) -> void:
	_data = data
	grid_size = data.config.workshop_size
	for type_id in data.layout.station_cells:
		if data.stations.has(type_id):
			placements.append(
				MachinePlacement.new(type_id, type_id, data.layout.station_cells[type_id])
			)


func placement(instance_id: StringName) -> MachinePlacement:
	for item in placements:
		if item.instance_id == instance_id:
			return item
	return null


func type_of(instance_id: StringName) -> StringName:
	var item := placement(instance_id)
	return item.type_id if item != null else &""


func count_of(type_id: StringName) -> int:
	var total := 0
	for item in placements:
		if item.type_id == type_id:
			total += 1
	return total


## Makine, depo ve bekleme alanları dahil dolu hücreler.
func occupied_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = [_data.layout.output_cell, _data.layout.reject_cell]
	cells.append_array(_data.layout.idle_cells)
	for item in placements:
		cells.append(item.cell)
	return cells


func is_cell_free(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, grid_size).has_point(cell) and cell not in occupied_cells()


func free_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in grid_size.y:
		for x in grid_size.x:
			var cell := Vector2i(x, y)
			if is_cell_free(cell):
				result.append(cell)
	return result


## Makine türü bu aşamada alınabilir mi?
func is_unlocked(type_id: StringName) -> bool:
	return _data.stations.has(type_id) and _data.stations[type_id].stage <= stage


## Yerleştirme neden olmaz? Olursa boş metin döner (fiyat oturumda denetlenir).
func placement_problem(type_id: StringName, cell: Vector2i) -> String:
	if not _data.stations.has(type_id):
		return "Bilinmeyen makine"
	if not is_unlocked(type_id):
		return "%d. aşamada açılır" % _data.stations[type_id].stage
	if not is_cell_free(cell):
		return "Hücre dolu"
	return ""


func add_to_inventory(type_id: StringName) -> void:
	inventory.append(type_id)
	inventory_changed.emit()


## Depodan bir makine çıkarır; yoksa false.
func take_from_inventory(type_id: StringName) -> bool:
	if type_id not in inventory:
		return false
	inventory.erase(type_id)
	inventory_changed.emit()
	return true


func place(type_id: StringName, cell: Vector2i) -> MachinePlacement:
	if placement_problem(type_id, cell) != "":
		return null
	var item := MachinePlacement.new(next_instance_id(type_id), type_id, cell)
	placements.append(item)
	machine_placed.emit(item)
	return item


## Kurulu makine bu hücreye neden taşınamaz? Taşınabilirse boş metin.
func move_problem(instance_id: StringName, cell: Vector2i) -> String:
	if placement(instance_id) == null:
		return "Bilinmeyen makine"
	if is_cell_free(cell) or placement_at(cell) != null:
		return ""
	return "Buraya makine konamaz"


## Makineyi taşır; hedefte makine varsa ikisi yer değiştirir.
func move(instance_id: StringName, cell: Vector2i) -> bool:
	if move_problem(instance_id, cell) != "":
		return false
	var item := placement(instance_id)
	var other := placement_at(cell)
	if other == item:
		return true
	if other != null:
		other.cell = item.cell
	item.cell = cell
	machine_moved.emit(item)
	if other != null:
		machine_moved.emit(other)
	return true


func placement_at(cell: Vector2i) -> MachinePlacement:
	for item in placements:
		if item.cell == cell:
			return item
	return null


## Kayıttan makine geri koyar (kural denetimi ve ödeme olmadan). Baştan kurulu makinelerin de
## yeri değişmiş olabilir; onların yalnız hücresi güncellenir.
func restore(instance_id: StringName, type_id: StringName, cell: Vector2i) -> void:
	if not _data.stations.has(type_id):
		return
	var existing := placement(instance_id)
	if existing != null:
		existing.cell = cell
		return
	var item := MachinePlacement.new(instance_id, type_id, cell)
	placements.append(item)
	machine_placed.emit(item)


func next_instance_id(type_id: StringName) -> StringName:
	if placement(type_id) == null:
		return type_id
	var index := 2
	while placement(StringName("%s_%d" % [type_id, index])) != null:
		index += 1
	return StringName("%s_%d" % [type_id, index])


## Bir sonraki büyüme aşaması (yoksa null).
func next_stage() -> StageDef:
	for item in _data.config.stages:
		if item.stage == stage + 1:
			return item
	return null


func current_stage() -> StageDef:
	for item in _data.config.stages:
		if item.stage == stage:
			return item
	return null


## Bir sonraki aşamaya geçer: atölye büyür (+x, +y yönünde, mevcut hücreler aynı kalır).
func advance_stage() -> bool:
	var target := next_stage()
	if target == null:
		return false
	stage = target.stage
	grid_size = Vector2i(maxi(grid_size.x, target.size.x), maxi(grid_size.y, target.size.y))
	expanded.emit(stage, grid_size)
	return true
