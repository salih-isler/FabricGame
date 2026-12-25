class_name ArtStationModels
extends RefCounted
## Üretim makinelerinin 3B modelleri. İşçi +z yanında durur; ürün -x yanından girer, +x'ten çıkar.

const Kit := preload("res://tools/art/model_kit.gd")


static func names() -> Array[String]:
	return [
		"saw", "sander", "assembly", "paint_booth", "panel_saw", "edge_bander", "upholstery", "cnc"
	]


static func build(root: Node3D, name: String) -> void:
	var kit := Kit.new(root)
	match name:
		"saw":
			_saw(kit)
		"sander":
			_sander(kit)
		"assembly":
			_assembly(kit)
		"paint_booth":
			_paint_booth(kit)
		"panel_saw":
			_panel_saw(kit)
		"edge_bander":
			_edge_bander(kit)
		"upholstery":
			_upholstery(kit)
		"cnc":
			_cnc(kit)


static func _control_panel(kit: Kit, at: Vector3, color: Color) -> void:
	kit.box(at, Vector3(0.03, 0.34, 0.03), Kit.metal(Kit.DARK))
	kit.box(at + Vector3(0, 0.32, 0), Vector3(0.13, 0.12, 0.05), Kit.paint(color))
	kit.box(at + Vector3(-0.02, 0.375, 0.026), Vector3(0.065, 0.045, 0.006), Kit.glow(Color(0.2, 0.7, 0.75), 0.6))
	kit.cylinder(at + Vector3(0.04, 0.4, 0.03), 0.012, 0.012, Kit.paint(Color(0.1, 0.65, 0.2)), "z")
	kit.cylinder(at + Vector3(0.04, 0.36, 0.032), 0.015, 0.016, Kit.paint(Color(0.85, 0.08, 0.06)), "z")


static func _hazard(kit: Kit, at: Vector3, length: float) -> void:
	var count := int(length / 0.05)
	for i in count:
		var color := Kit.YELLOW if i % 2 == 0 else Kit.DARK
		var x := at.x - length / 2.0 + (i + 0.5) * length / count
		kit.box(Vector3(x, at.y, at.z), Vector3(length / count, 0.03, 0.006), Kit.paint(color))


static func _duct(kit: Kit, from: Vector3) -> void:
	kit.hose([from, from + Vector3(0, 0.16, -0.04), from + Vector3(0, 0.42, -0.08)], 0.035, Kit.metal(Color(0.72, 0.74, 0.76), 0.4))


static func _saw(kit: Kit) -> void:
	var red := Kit.paint(Color(0.66, 0.1, 0.08))
	var body := Kit.paint(Color(0.3, 0.32, 0.34))
	kit.box(Vector3(0, 0, 0), Vector3(0.52, 0.05, 0.44), Kit.paint(Kit.DARK))
	kit.box(Vector3(0, 0.05, 0), Vector3(0.48, 0.2, 0.4), body)
	kit.box(Vector3(0, 0.12, 0.201), Vector3(0.3, 0.08, 0.004), red)
	kit.box(Vector3(0.241, 0.1, 0), Vector3(0.004, 0.1, 0.24), red)
	kit.cylinder(Vector3(-0.16, 0.16, 0.215), 0.045, 0.02, Kit.metal(Kit.DARK), "z")
	# Döküm tabla ve uzatma.
	kit.box(Vector3(-0.02, 0.25, 0), Vector3(0.84, 0.025, 0.56), Kit.metal(Color(0.7, 0.72, 0.74), 0.25))
	kit.box(Vector3(-0.02, 0.2752, 0.17), Vector3(0.84, 0.002, 0.02), Kit.metal(Color(0.35, 0.37, 0.4)))
	for x: float in [-0.4, 0.36]:
		for z: float in [-0.22, 0.22]:
			kit.rod(Vector3(x, 0, z), Vector3(x * 0.95, 0.25, z), 0.013, Kit.metal(Kit.DARK))
	# Bıçak, koruyucu ve paralel cetvel.
	kit.cylinder(Vector3(0, 0.285, 0.05), 0.09, 0.008, Kit.metal(Color(0.9, 0.92, 0.95), 0.15), "z")
	kit.box(Vector3(0.02, 0.35, 0.05), Vector3(0.22, 0.045, 0.05), red)
	kit.rod(Vector3(0.12, 0.38, 0.05), Vector3(0.2, 0.5, -0.24), 0.012, Kit.metal())
	kit.rod(Vector3(0.2, 0.28, -0.24), Vector3(0.2, 0.52, -0.24), 0.014, Kit.metal())
	kit.box(Vector3(-0.02, 0.275, -0.12), Vector3(0.84, 0.045, 0.025), Kit.metal(Color(0.82, 0.83, 0.85)))
	# Kesilen levha ve kesilmiş parçalar.
	kit.box(Vector3(-0.17, 0.276, 0.0), Vector3(0.36, 0.022, 0.17), Kit.wood())
	kit.box(Vector3(0.26, 0.276, -0.04), Vector3(0.2, 0.022, 0.1), Kit.wood(Color(0.9, 0.72, 0.5)))
	_hazard(kit, Vector3(-0.02, 0.222, 0.283), 0.8)
	_control_panel(kit, Vector3(0.36, 0, 0.32), Color(0.5, 0.52, 0.55))
	_duct(kit, Vector3(-0.2, 0.2, -0.24))
	# Zeminde talaş.
	kit.sphere(Vector3(0.14, 0.0, 0.3), 0.07, Kit.wood(Color(0.92, 0.77, 0.52)), 0.25)


static func _sander(kit: Kit) -> void:
	var yellow := Kit.paint(Color(0.86, 0.6, 0.08))
	var body := Kit.paint(Color(0.8, 0.81, 0.8))
	kit.box(Vector3(0, 0, 0), Vector3(0.6, 0.2, 0.42), Kit.paint(Color(0.26, 0.28, 0.3)))
	# Taşıyıcı bant.
	kit.box(Vector3(0, 0.2, 0), Vector3(0.88, 0.035, 0.36), Kit.metal(Kit.DARK))
	kit.box(Vector3(0, 0.235, 0), Vector3(0.86, 0.006, 0.3), Kit.paint(Kit.RUBBER, 0.9))
	for x: float in [-0.44, 0.44]:
		kit.cylinder(Vector3(x, 0.218, 0), 0.022, 0.34, Kit.metal(), "z")
	# Zımpara kafası gövdesi.
	kit.box(Vector3(0, 0.29, 0), Vector3(0.42, 0.24, 0.46), body)
	kit.box(Vector3(0, 0.53, 0), Vector3(0.38, 0.03, 0.42), Kit.paint(Color(0.55, 0.57, 0.58)))
	kit.box(Vector3(0, 0.33, 0.232), Vector3(0.36, 0.06, 0.004), yellow)
	kit.box(Vector3(0, 0.43, 0.232), Vector3(0.3, 0.06, 0.004), Kit.paint(Color(0.35, 0.37, 0.39)))
	kit.box(Vector3(0.212, 0.34, 0), Vector3(0.004, 0.14, 0.36), yellow)
	for x: float in [-0.19, 0.19]:
		for z: float in [-0.2, 0.2]:
			kit.box(Vector3(x, 0.2, z), Vector3(0.035, 0.1, 0.035), Kit.metal(Kit.DARK))
	kit.box(Vector3(-0.3, 0.241, 0), Vector3(0.24, 0.022, 0.2), Kit.wood(Color(0.78, 0.58, 0.36)))
	kit.box(Vector3(0.32, 0.241, 0), Vector3(0.22, 0.022, 0.2), Kit.wood(Color(0.93, 0.76, 0.54)))
	_control_panel(kit, Vector3(-0.3, 0, 0.3), Color(0.86, 0.6, 0.08))
	_duct(kit, Vector3(0, 0.55, -0.08))
	kit.cylinder(Vector3(0.12, 0.58, 0.12), 0.02, 0.05, Kit.glow(Color(0.25, 0.9, 0.35), 0.8))


static func _chair(kit: Kit, at: Vector3, size: float, material: Material) -> void:
	kit.table(at, Vector3(size, 0.018, size), size * 1.05, material, material, 0.018)
	for z: float in [-1.0, 1.0]:
		kit.box(at + Vector3(-size / 2.0 + 0.012, size * 1.05, z * (size / 2.0 - 0.012)), Vector3(0.018, size * 1.1, 0.018), material)
	for y: float in [1.45, 1.85]:
		kit.box(at + Vector3(-size / 2.0 + 0.012, size * y, 0), Vector3(0.012, size * 0.22, size), material)


static func _assembly(kit: Kit) -> void:
	var blue := Kit.paint(Color(0.1, 0.3, 0.52))
	kit.table(Vector3.ZERO, Vector3(0.86, 0.045, 0.52), 0.29, Kit.wood(Color(0.72, 0.5, 0.29)), Kit.paint(Color(0.24, 0.26, 0.28)), 0.05)
	kit.box(Vector3(0, 0.07, 0), Vector3(0.78, 0.018, 0.44), Kit.metal(Color(0.5, 0.52, 0.55)))
	kit.box(Vector3(0.27, 0.06, 0.02), Vector3(0.24, 0.185, 0.44), blue)
	for y: float in [0.08, 0.14, 0.2]:
		kit.box(Vector3(0.27, y, 0.242), Vector3(0.2, 0.04, 0.006), Kit.paint(Color(0.16, 0.4, 0.66)))
		kit.box(Vector3(0.27, y + 0.017, 0.248), Vector3(0.08, 0.008, 0.01), Kit.metal())
	kit.box(Vector3(-0.2, 0.088, 0), Vector3(0.22, 0.07, 0.2), Kit.wood(Color(0.7, 0.52, 0.33)))
	# Arkada alet panosu.
	kit.box(Vector3(0, 0.29, -0.25), Vector3(0.86, 0.34, 0.02), Kit.paint(Color(0.56, 0.6, 0.62)))
	for x: float in [-0.42, 0.42]:
		kit.box(Vector3(x, 0.0, -0.25), Vector3(0.03, 0.64, 0.03), Kit.metal(Kit.DARK))
	var tool_colors := [Color(0.8, 0.12, 0.08), Color(0.95, 0.68, 0.06), Color(0.1, 0.35, 0.6), Color(0.15, 0.15, 0.16), Color(0.8, 0.12, 0.08)]
	for i in 7:
		var x := -0.34 + i * 0.11
		kit.box(Vector3(x, 0.45, -0.234), Vector3(0.022, 0.1, 0.012), Kit.metal(Color(0.8, 0.82, 0.85)))
		kit.box(Vector3(x, 0.39, -0.232), Vector3(0.028, 0.07, 0.018), Kit.paint(tool_colors[i % 5]))
	kit.box(Vector3(0, 0.61, -0.18), Vector3(0.6, 0.02, 0.07), Kit.paint(Color(0.85, 0.86, 0.86)))
	kit.box(Vector3(0, 0.604, -0.18), Vector3(0.56, 0.008, 0.04), Kit.glow(Color(1.0, 0.97, 0.88), 1.2))
	# Yarım sandalye, mengene, matkap, tutkal.
	_chair(kit, Vector3(-0.12, 0.29, 0.02), 0.15, Kit.wood(Color(0.92, 0.74, 0.5)))
	kit.box(Vector3(-0.38, 0.29, 0.16), Vector3(0.08, 0.05, 0.1), Kit.paint(Color(0.12, 0.35, 0.55)))
	kit.rod(Vector3(-0.44, 0.315, 0.2), Vector3(-0.44, 0.315, 0.34), 0.008, Kit.metal())
	kit.box(Vector3(0.18, 0.29, 0.1), Vector3(0.09, 0.035, 0.03), Kit.paint(Kit.YELLOW))
	kit.box(Vector3(0.155, 0.29, 0.13), Vector3(0.03, 0.02, 0.06), Kit.paint(Kit.DARK))
	kit.cylinder(Vector3(0.33, 0.33, -0.05), 0.022, 0.08, Kit.paint(Color(0.93, 0.93, 0.9)))
	kit.cylinder(Vector3(0.33, 0.38, -0.05), 0.008, 0.03, Kit.paint(Color(0.8, 0.15, 0.1)))
	kit.box(Vector3(0.3, 0.29, 0.08), Vector3(0.1, 0.012, 0.03), Kit.wood(), Vector3(0, 25, 0))


static func _paint_booth(kit: Kit) -> void:
	var sheet := Kit.metal(Color(0.78, 0.8, 0.82), 0.45)
	var trim := Kit.paint(Color(0.38, 0.2, 0.46))
	kit.box(Vector3(0, 0, 0), Vector3(0.92, 0.03, 0.88), Kit.metal(Color(0.32, 0.34, 0.36)))
	for i in 9:
		kit.box(Vector3(-0.38 + i * 0.095, 0.03, 0.02), Vector3(0.012, 0.004, 0.78), Kit.metal(Color(0.5, 0.52, 0.55)))
	# Arka ve sol duvar; önü ve sağı açık.
	kit.box(Vector3(0, 0.03, -0.42), Vector3(0.92, 0.78, 0.04), sheet)
	kit.box(Vector3(-0.44, 0.03, 0), Vector3(0.04, 0.78, 0.88), sheet)
	kit.box(Vector3(0, 0.81, -0.32), Vector3(0.92, 0.07, 0.24), sheet)
	kit.box(Vector3(0, 0.81, -0.197), Vector3(0.92, 0.07, 0.008), trim)
	kit.box(Vector3(0, 0.8, -0.3), Vector3(0.7, 0.01, 0.08), Kit.glow(Color(1.0, 0.98, 0.92), 2.0))
	# Filtre panelleri.
	for i in 3:
		kit.box(Vector3(-0.24 + i * 0.27, 0.2, -0.396), Vector3(0.24, 0.44, 0.01), Kit.paint(Color(0.88, 0.87, 0.8), 0.95))
		for j in 5:
			kit.box(Vector3(-0.24 + i * 0.27, 0.25 + j * 0.085, -0.39), Vector3(0.24, 0.008, 0.008), Kit.metal(Color(0.6, 0.6, 0.6)))
	kit.box(Vector3(0.44, 0.03, -0.42), Vector3(0.05, 0.85, 0.05), trim)
	kit.box(Vector3(-0.44, 0.03, 0.42), Vector3(0.05, 0.78, 0.05), trim)
	kit.cylinder(Vector3(0.1, 1.0, -0.3), 0.08, 0.26, Kit.metal(Color(0.7, 0.72, 0.74)))
	# Döner sehpa üstünde boyanan sandalye.
	kit.cylinder(Vector3(0.05, 0.05, 0.0), 0.15, 0.03, Kit.metal(Kit.DARK))
	kit.cylinder(Vector3(0.05, 0.1, 0.0), 0.03, 0.1, Kit.metal())
	kit.cylinder(Vector3(0.05, 0.155, 0.0), 0.16, 0.015, Kit.metal(Color(0.5, 0.5, 0.52)))
	_chair(kit, Vector3(0.05, 0.162, 0.0), 0.19, Kit.wood(Color(0.5, 0.26, 0.12)))
	# Boya kovaları ve tabanca.
	var cans := [Color(0.5, 0.26, 0.12), Color(0.85, 0.83, 0.76), Color(0.2, 0.35, 0.5)]
	for i in 3:
		var at := Vector3(-0.33, 0.08, -0.22 + i * 0.13)
		kit.cylinder(at, 0.048, 0.1, Kit.metal(Color(0.8, 0.82, 0.84)))
		kit.cylinder(at + Vector3(0, 0.051, 0), 0.042, 0.004, Kit.paint(cans[i], 0.2))
	kit.hose([Vector3(-0.41, 0.4, 0.2), Vector3(-0.3, 0.15, 0.25), Vector3(-0.2, 0.05, 0.3)], 0.01, Kit.paint(Color(0.8, 0.1, 0.08)))


static func _panel_saw(kit: Kit) -> void:
	var orange := Kit.paint(Color(0.82, 0.42, 0.05))
	var body := Kit.paint(Color(0.84, 0.85, 0.84))
	kit.box(Vector3(0.05, 0, -0.04), Vector3(0.54, 0.24, 0.42), body)
	kit.box(Vector3(0.05, 0.03, 0.172), Vector3(0.5, 0.05, 0.004), orange)
	kit.box(Vector3(0.05, 0.24, -0.06), Vector3(0.76, 0.03, 0.46), Kit.metal(Color(0.7, 0.72, 0.74), 0.25))
	# Kayar tabla.
	kit.box(Vector3(0, 0.2, 0.27), Vector3(0.94, 0.05, 0.12), Kit.metal(Color(0.5, 0.52, 0.55)))
	kit.box(Vector3(-0.06, 0.25, 0.27), Vector3(0.8, 0.022, 0.14), Kit.metal(Color(0.85, 0.87, 0.89), 0.2))
	kit.rod(Vector3(-0.4, 0.28, 0.33), Vector3(0.36, 0.28, 0.33), 0.012, orange)
	kit.box(Vector3(-0.4, 0, 0.27), Vector3(0.05, 0.2, 0.08), Kit.metal(Kit.DARK))
	kit.box(Vector3(0.4, 0, 0.27), Vector3(0.05, 0.2, 0.08), Kit.metal(Kit.DARK))
	kit.cylinder(Vector3(0.05, 0.28, 0.17), 0.08, 0.008, Kit.metal(Color(0.92, 0.94, 0.96), 0.12), "z")
	# Üst koruyucu kolu.
	kit.box(Vector3(0.38, 0, -0.33), Vector3(0.05, 0.6, 0.05), body)
	kit.box(Vector3(0.38, 0.56, -0.08), Vector3(0.05, 0.05, 0.52), body)
	kit.box(Vector3(0.21, 0.42, 0.17), Vector3(0.38, 0.02, 0.03), Kit.metal())
	kit.box(Vector3(0.05, 0.37, 0.17), Vector3(0.22, 0.05, 0.05), orange)
	kit.box(Vector3(0.38, 0.4, 0.17), Vector3(0.02, 0.18, 0.02), Kit.metal())
	kit.box(Vector3(-0.1, 0.272, -0.02), Vector3(0.5, 0.02, 0.3), Kit.wood(Color(0.88, 0.7, 0.47)))
	_control_panel(kit, Vector3(-0.38, 0, -0.28), Color(0.82, 0.42, 0.05))
	_duct(kit, Vector3(0.1, 0.24, -0.3))


static func _edge_bander(kit: Kit) -> void:
	var green := Kit.paint(Color(0.1, 0.42, 0.22))
	var body := Kit.paint(Color(0.86, 0.87, 0.86))
	kit.box(Vector3(0, 0, -0.04), Vector3(0.94, 0.22, 0.36), Kit.paint(Color(0.3, 0.32, 0.34)))
	kit.box(Vector3(0, 0.22, 0.1), Vector3(0.96, 0.03, 0.22), Kit.metal(Kit.DARK))
	for i in 12:
		kit.cylinder(Vector3(-0.44 + i * 0.08, 0.255, 0.13), 0.012, 0.14, Kit.metal(), "z")
	kit.box(Vector3(0.05, 0.25, -0.1), Vector3(0.74, 0.22, 0.24), body)
	kit.box(Vector3(0.05, 0.42, 0.022), Vector3(0.74, 0.035, 0.004), green)
	for i in 3:
		kit.box(Vector3(-0.18 + i * 0.23, 0.3, 0.022), Vector3(0.18, 0.1, 0.006), Kit.paint(Color(0.25, 0.3, 0.33), 0.1))
	kit.box(Vector3(0, 0.27, 0.13), Vector3(0.3, 0.02, 0.14), Kit.wood())
	# Bant makarası.
	kit.cylinder(Vector3(-0.4, 0.3, -0.12), 0.13, 0.012, Kit.metal(), "y")
	kit.cylinder(Vector3(-0.4, 0.33, -0.12), 0.11, 0.045, Kit.wood(Color(0.75, 0.55, 0.34)), "y")
	kit.cylinder(Vector3(-0.4, 0.34, -0.12), 0.03, 0.07, Kit.metal(Kit.DARK), "y")
	_control_panel(kit, Vector3(-0.3, 0, 0.3), Color(0.1, 0.42, 0.22))
	_duct(kit, Vector3(0.28, 0.47, -0.1))


static func _upholstery(kit: Kit) -> void:
	var fabric := Kit.paint(Color(0.2, 0.36, 0.48), 0.98)
	kit.table(Vector3(0, 0, 0.04), Vector3(0.88, 0.035, 0.56), 0.28, Kit.wood(Color(0.8, 0.62, 0.4)), Kit.metal(Kit.DARK), 0.04)
	kit.box(Vector3(-0.16, 0.281, 0.02), Vector3(0.42, 0.004, 0.46), fabric)
	# Yarım koltuk minderi.
	kit.box(Vector3(-0.2, 0.285, 0.0), Vector3(0.26, 0.07, 0.24), fabric)
	kit.box(Vector3(-0.2, 0.35, -0.1), Vector3(0.26, 0.1, 0.06), fabric)
	# Dikiş makinesi.
	kit.box(Vector3(0.24, 0.28, 0.1), Vector3(0.22, 0.02, 0.1), Kit.paint(Color(0.9, 0.9, 0.88)))
	kit.box(Vector3(0.32, 0.3, 0.1), Vector3(0.05, 0.12, 0.06), Kit.paint(Color(0.9, 0.9, 0.88)))
	kit.box(Vector3(0.23, 0.39, 0.1), Vector3(0.2, 0.05, 0.06), Kit.paint(Color(0.9, 0.9, 0.88)))
	kit.box(Vector3(0.15, 0.33, 0.1), Vector3(0.03, 0.07, 0.04), Kit.paint(Color(0.9, 0.9, 0.88)))
	kit.cylinder(Vector3(0.36, 0.38, 0.1), 0.035, 0.02, Kit.metal(), "x")
	# Arkada kumaş topları rafı.
	for x: float in [-0.42, 0.42]:
		kit.box(Vector3(x, 0, -0.34), Vector3(0.035, 0.66, 0.14), Kit.paint(Color(0.3, 0.32, 0.35)))
	var rolls := [Color(0.62, 0.12, 0.1), Color(0.2, 0.36, 0.48), Color(0.72, 0.62, 0.42), Color(0.25, 0.42, 0.28), Color(0.5, 0.48, 0.46)]
	for i in 5:
		var at := Vector3(0, 0.36 + (i / 2) * 0.13, -0.38 + (i % 2) * 0.1)
		kit.cylinder(at, 0.05, 0.8, Kit.paint(rolls[i], 0.98), "x")


static func _cnc(kit: Kit) -> void:
	var blue := Kit.paint(Color(0.08, 0.28, 0.5))
	var body := Kit.paint(Color(0.86, 0.88, 0.9))
	kit.box(Vector3(0, 0, 0), Vector3(0.92, 0.2, 0.66), body)
	kit.box(Vector3(0, 0.03, 0.331), Vector3(0.86, 0.06, 0.004), blue)
	kit.box(Vector3(0.461, 0.03, 0), Vector3(0.004, 0.06, 0.6), blue)
	kit.box(Vector3(0, 0.2, 0), Vector3(0.88, 0.02, 0.56), Kit.metal(Kit.DARK))
	for i in 8:
		kit.box(Vector3(-0.385 + i * 0.11, 0.22, 0), Vector3(0.09, 0.012, 0.54), Kit.metal(Color(0.6, 0.62, 0.65)))
	kit.box(Vector3(-0.05, 0.232, 0.02), Vector3(0.6, 0.02, 0.4), Kit.wood(Color(0.88, 0.7, 0.47)))
	for i in 3:
		kit.box(Vector3(-0.2 + i * 0.15, 0.2525, 0.02), Vector3(0.09, 0.002, 0.26), Kit.wood(Color(0.55, 0.36, 0.2)))
	# Köprü ve freze kafası.
	for z: float in [-0.35, 0.35]:
		kit.box(Vector3(0.16, 0.16, z), Vector3(0.15, 0.36, 0.05), blue)
	kit.box(Vector3(0.16, 0.42, 0), Vector3(0.13, 0.13, 0.75), body)
	kit.box(Vector3(0.228, 0.46, 0), Vector3(0.006, 0.05, 0.6), blue)
	kit.box(Vector3(0.07, 0.36, 0.05), Vector3(0.07, 0.24, 0.13), Kit.paint(Color(0.25, 0.27, 0.3)))
	kit.cylinder(Vector3(0.07, 0.31, 0.05), 0.03, 0.12, Kit.metal())
	kit.cylinder(Vector3(0.07, 0.25, 0.05), 0.008, 0.05, Kit.metal())
	kit.hose([Vector3(0.07, 0.6, 0.05), Vector3(0.12, 0.72, -0.05), Vector3(0.16, 0.56, -0.25)], 0.028, Kit.paint(Kit.RUBBER))
	_control_panel(kit, Vector3(-0.4, 0.0, 0.4), Color(0.86, 0.88, 0.9))
	kit.cylinder(Vector3(0.16, 0.6, 0.3), 0.016, 0.05, Kit.glow(Color(0.2, 0.9, 0.35), 1.0))
	kit.cylinder(Vector3(0.16, 0.64, 0.3), 0.016, 0.03, Kit.paint(Color(0.9, 0.6, 0.05)))
