class_name WorkshopLayout
extends RefCounted
## Atölyedeki yerleşim (data/config/workshop_layout.json): hangi istasyon hangi hücrede.

var station_cells: Dictionary[StringName, Vector2i] = {}
## Biten ürünlerin bırakıldığı hücre.
var output_cell: Vector2i
## Hatalı ürünlerin atıldığı kutunun hücresi.
var reject_cell: Vector2i
## Boştaki işçilerin beklediği hücreler (sırayla).
var idle_cells: Array[Vector2i] = []


static func from_dict(data: Dictionary, reader: DataReader) -> WorkshopLayout:
	var layout := WorkshopLayout.new()
	for raw in reader.read_array(data, "stations"):
		if not raw is Dictionary:
			reader.add_error("'stations' içindeki her öğe nesne olmalı")
			continue
		var station_id := StringName(reader.read_string(raw, "station"))
		var cell := reader.read_vector2i(raw, "cell", 0, 63)
		if layout.station_cells.has(station_id):
			reader.add_error("'%s' istasyonu iki kez yerleştirilmiş" % station_id)
		elif cell in layout.station_cells.values():
			reader.add_error("%s hücresinde zaten bir istasyon var" % cell)
		else:
			layout.station_cells[station_id] = cell
	layout.output_cell = reader.read_vector2i(data, "output_cell", 0, 63)
	if layout.output_cell in layout.station_cells.values():
		reader.add_error("'output_cell' bir istasyonla aynı hücrede")
	layout.reject_cell = reader.read_vector2i(data, "reject_cell", 0, 63)
	if (
		layout.reject_cell in layout.station_cells.values()
		or layout.reject_cell == layout.output_cell
	):
		reader.add_error("'reject_cell' dolu bir hücrede")
	for raw_cell in reader.read_array(data, "idle_cells", true):
		var pair := {"cell": raw_cell}
		var cell := reader.read_vector2i(pair, "cell", 0, 63)
		if (
			cell in layout.station_cells.values()
			or cell in [layout.output_cell, layout.reject_cell]
		):
			reader.add_error("bekleme hücresi %s dolu bir hücrede" % cell)
		layout.idle_cells.append(cell)
	return layout
