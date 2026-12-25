class_name ArtPropModels
extends RefCounted
## Ürünler, atölye eşyaları, duvar parçaları, kamyon ve dış dünyanın 3B modelleri.
## Ürünler beyaza yakın çizilir; oyunda ahşap, cila ya da kumaş rengiyle boyanır.

const Kit := preload("res://tools/art/model_kit.gd")
const WHITE := Color(0.97, 0.97, 0.97)
const PRODUCTS: Array[String] = [
	"planks", "chair", "table", "coffee_table", "shelf", "wardrobe", "tv_unit", "sofa", "armchair"
]
const PROPS: Array[String] = [
	"pallet", "carton", "reject_bin", "lumber_rack", "shelving", "tool_cabinet", "electric_cabinet",
	"barrels", "forklift", "display_shelf", "counter"
]
## Sol duvara yaslananlar: 90 derece dönük (+x yönüne bakar).
const SIDE_PROPS: Array[String] = ["lumber_rack", "shelving", "tool_cabinet"]
const WALLS: Array[String] = ["plain", "window", "column"]
const HOUSES: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3)]


static func product(root: Node3D, name: String) -> void:
	var kit := Kit.new(root)
	var m := Kit.wood(WHITE)
	match name:
		"planks":
			for i in 3:
				for j in 3:
					kit.box(Vector3(0.0 + j * 0.008, 0.026 * i, -0.05 + j * 0.05), Vector3(0.3, 0.022, 0.044), m)
			for x: float in [-0.08, 0.09]:
				kit.box(Vector3(x, 0, 0), Vector3(0.012, 0.081, 0.16), Kit.paint(Color(0.25, 0.25, 0.27)))
		"chair":
			ArtStationModels._chair(kit, Vector3.ZERO, 0.15, m)
		"table":
			kit.table(Vector3.ZERO, Vector3(0.34, 0.022, 0.22), 0.2, m, m, 0.026)
		"coffee_table":
			kit.table(Vector3.ZERO, Vector3(0.28, 0.022, 0.18), 0.11, m, m, 0.026)
			kit.box(Vector3(0, 0.03, 0), Vector3(0.24, 0.012, 0.14), m)
		"shelf":
			for x: float in [-0.12, 0.12]:
				kit.box(Vector3(x, 0, 0), Vector3(0.016, 0.42, 0.1), m)
			for i in 5:
				kit.box(Vector3(0, 0.01 + i * 0.098, 0), Vector3(0.24, 0.014, 0.1), m)
			kit.box(Vector3(0, 0, -0.047), Vector3(0.24, 0.41, 0.006), m)
		"wardrobe":
			_cabinet(kit, Vector3(0.3, 0.42, 0.15), m, 3)
		"tv_unit":
			_cabinet(kit, Vector3(0.4, 0.13, 0.14), m, 3)
		"sofa":
			_sofa(kit, 0.42)
		"armchair":
			_sofa(kit, 0.24)


static func _cabinet(kit: Kit, size: Vector3, m: Material, doors: int) -> void:
	kit.box(Vector3(0, 0, 0), Vector3(size.x * 0.94, 0.02, size.z * 0.9), Kit.wood(Color(0.5, 0.5, 0.5)))
	kit.box(Vector3(0, 0.02, 0), size, m)
	var wide := size.x / doors
	for i in doors:
		var x := -size.x / 2.0 + (i + 0.5) * wide
		kit.box(Vector3(x, 0.032, size.z / 2.0), Vector3(wide - 0.01, size.y - 0.024, 0.01), m)
		kit.box(Vector3(x + wide * 0.32, 0.02 + size.y * 0.45, size.z / 2.0 + 0.009), Vector3(0.008, size.y * 0.16, 0.008), Kit.metal(Kit.DARK))


static func _sofa(kit: Kit, width: float) -> void:
	var fabric := Kit.paint(WHITE, 0.98)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.07, 0.07]:
			kit.box(Vector3(x * (width / 2.0 - 0.02), 0, z), Vector3(0.018, 0.03, 0.018), Kit.paint(Kit.DARK))
	kit.box(Vector3(0, 0.03, 0), Vector3(width, 0.06, 0.2), fabric)
	kit.box(Vector3(0, 0.05, -0.085), Vector3(width, 0.16, 0.05), fabric)
	for x: float in [-1.0, 1.0]:
		kit.box(Vector3(x * (width / 2.0 - 0.02), 0.05, 0.0), Vector3(0.045, 0.095, 0.2), fabric)
	var seats := 2 if width > 0.3 else 1
	var wide := (width - 0.09) / seats
	for i in seats:
		var x := -width / 2.0 + 0.045 + (i + 0.5) * wide
		kit.box(Vector3(x, 0.088, 0.02), Vector3(wide - 0.008, 0.03, 0.15), fabric)


static func prop(root: Node3D, name: String) -> void:
	var kit := Kit.new(root)
	match name:
		"pallet":
			_pallet(kit, Vector3.ZERO, 0.62)
		"carton":
			var card := Kit.paint(Color(0.72, 0.52, 0.32), 0.95)
			kit.box(Vector3.ZERO, Vector3(0.2, 0.17, 0.2), card)
			kit.box(Vector3(0, 0.1702, 0), Vector3(0.2, 0.001, 0.035), Kit.paint(Color(0.86, 0.74, 0.54)))
			kit.box(Vector3(0, 0.12, 0.1005), Vector3(0.035, 0.05, 0.001), Kit.paint(Color(0.86, 0.74, 0.54)))
			kit.box(Vector3(0.055, 0.03, 0.1005), Vector3(0.05, 0.04, 0.001), Kit.paint(Color(0.92, 0.92, 0.9)))
		"reject_bin":
			_reject_bin(kit)
		"lumber_rack":
			_lumber_rack(kit)
		"shelving":
			_shelving(kit)
		"tool_cabinet":
			var red := Kit.paint(Color(0.7, 0.09, 0.07), 0.3)
			kit.box(Vector3(0, 0.03, 0), Vector3(0.36, 0.36, 0.24), red)
			for i in 5:
				kit.box(Vector3(0, 0.05 + i * 0.065, 0.122), Vector3(0.32, 0.055, 0.006), Kit.paint(Color(0.78, 0.13, 0.1), 0.3))
				kit.box(Vector3(0, 0.09 + i * 0.065, 0.128), Vector3(0.26, 0.008, 0.01), Kit.metal())
			kit.box(Vector3(0, 0.39, 0), Vector3(0.37, 0.015, 0.25), Kit.paint(Kit.DARK))
			kit.box(Vector3(-0.06, 0.405, 0), Vector3(0.14, 0.06, 0.09), Kit.paint(Kit.YELLOW))
			for x: float in [-0.14, 0.14]:
				kit.cylinder(Vector3(x, 0.02, 0.08), 0.02, 0.02, Kit.paint(Kit.RUBBER), "x")
		"electric_cabinet":
			kit.box(Vector3(0, 0, 0), Vector3(0.4, 0.72, 0.16), Kit.paint(Color(0.66, 0.68, 0.68)))
			for x: float in [-0.1, 0.1]:
				kit.box(Vector3(x, 0.04, 0.08), Vector3(0.185, 0.64, 0.008), Kit.paint(Color(0.72, 0.74, 0.74)))
				kit.box(Vector3(x * 0.25, 0.34, 0.088), Vector3(0.012, 0.06, 0.01), Kit.metal(Kit.DARK))
			kit.box(Vector3(-0.1, 0.5, 0.086), Vector3(0.07, 0.07, 0.003), Kit.paint(Kit.YELLOW))
			kit.box(Vector3(0.1, 0.52, 0.086), Vector3(0.09, 0.05, 0.003), Kit.paint(Color(0.15, 0.2, 0.25), 0.1))
			for i in 3:
				kit.cylinder(Vector3(0.07 + i * 0.03, 0.47, 0.09), 0.008, 0.01, Kit.glow([Color(0.9, 0.15, 0.1), Color(0.95, 0.7, 0.1), Color(0.2, 0.8, 0.3)][i], 0.7), "z")
			for i in 3:
				kit.cylinder(Vector3(-0.12 + i * 0.06, 1.1, -0.04), 0.014, 0.8, Kit.metal())
		"barrels":
			var colors := [Color(0.08, 0.28, 0.5), Color(0.08, 0.28, 0.5), Color(0.7, 0.35, 0.05)]
			for i in 3:
				var at: Vector3 = [Vector3(-0.13, 0, -0.05), Vector3(0.13, 0, -0.05), Vector3(0.0, 0, 0.14)][i]
				var m := Kit.paint(colors[i], 0.35)
				kit.cylinder(at + Vector3(0, 0.155, 0), 0.105, 0.31, m)
				for y: float in [0.01, 0.105, 0.205, 0.305]:
					kit.cylinder(at + Vector3(0, y, 0), 0.11, 0.012, m)
				kit.cylinder(at + Vector3(0.05, 0.315, 0), 0.018, 0.012, Kit.metal())
		"forklift":
			_forklift(kit)
		"display_shelf":
			var m := Kit.wood(Color(0.62, 0.42, 0.25))
			kit.box(Vector3.ZERO, Vector3(0.62, 0.05, 0.34), Kit.wood(Color(0.32, 0.21, 0.13)))
			kit.box(Vector3(0, 0.45, 0), Vector3(0.64, 0.035, 0.36), m)
			for x: float in [-0.3, 0.3]:
				kit.box(Vector3(x, 0.05, 0), Vector3(0.025, 0.4, 0.34), m)
			kit.box(Vector3(0, 0.05, -0.16), Vector3(0.6, 0.4, 0.015), Kit.wood(Color(0.75, 0.56, 0.36)))
			kit.box(Vector3(0, 0.24, 0), Vector3(0.58, 0.02, 0.32), m)
		"counter":
			kit.box(Vector3.ZERO, Vector3(0.64, 0.27, 0.32), Kit.wood(Color(0.42, 0.27, 0.16)))
			for i in 5:
				kit.box(Vector3(-0.25 + i * 0.125, 0.03, 0.162), Vector3(0.1, 0.2, 0.006), Kit.wood(Color(0.55, 0.36, 0.21)))
			kit.box(Vector3(0, 0.27, 0), Vector3(0.68, 0.025, 0.36), Kit.paint(Color(0.88, 0.86, 0.82), 0.2))
			kit.box(Vector3(0.12, 0.295, 0), Vector3(0.14, 0.03, 0.13), Kit.paint(Kit.DARK))
			kit.box(Vector3(0.12, 0.33, -0.02), Vector3(0.14, 0.1, 0.012), Kit.paint(Kit.DARK), Vector3(-15, 0, 0))
			kit.box(Vector3(0.12, 0.34, -0.012), Vector3(0.12, 0.08, 0.01), Kit.glow(Color(0.45, 0.75, 0.9), 0.5), Vector3(-15, 0, 0))


static func side_prop(root: Node3D, name: String) -> void:
	var holder := Node3D.new()
	holder.rotation_degrees.y = 90.0
	root.add_child(holder)
	prop(holder, name)


static func _pallet(kit: Kit, at: Vector3, size: float) -> void:
	var m := Kit.wood(Color(0.68, 0.5, 0.31))
	for i in 3:
		kit.box(at + Vector3(0, 0, (i - 1) * size * 0.44), Vector3(size, 0.03, 0.05), m)
	for i in 6:
		kit.box(at + Vector3((i - 2.5) * size * 0.185, 0.03, 0), Vector3(size * 0.14, 0.014, size), m)


static func _reject_bin(kit: Kit) -> void:
	var red := Kit.paint(Color(0.66, 0.1, 0.07), 0.5)
	kit.box(Vector3(0, 0.03, 0), Vector3(0.56, 0.02, 0.46), red)
	kit.box(Vector3(0, 0.03, 0.23), Vector3(0.58, 0.23, 0.02), red)
	kit.box(Vector3(0, 0.03, -0.23), Vector3(0.58, 0.23, 0.02), red)
	kit.box(Vector3(0.28, 0.03, 0), Vector3(0.02, 0.23, 0.46), red)
	kit.box(Vector3(-0.28, 0.03, 0), Vector3(0.02, 0.23, 0.46), red)
	for x: float in [-0.18, 0, 0.18]:
		kit.box(Vector3(x, 0.05, 0.245), Vector3(0.02, 0.18, 0.012), red)
	kit.box(Vector3(0, 0.255, 0.23), Vector3(0.6, 0.02, 0.035), red)
	kit.box(Vector3(0.28, 0.255, 0), Vector3(0.035, 0.02, 0.48), red)
	var scrap := Kit.wood(Color(0.7, 0.52, 0.33))
	for i in 7:
		kit.box(Vector3(-0.18 + i * 0.06, 0.13 + (i % 3) * 0.02, -0.08 + (i % 4) * 0.05), Vector3(0.24, 0.02, 0.04), scrap, Vector3(8 * (i % 3 - 1), i * 47, 12 * (i % 2)))


static func _lumber_rack(kit: Kit) -> void:
	var frame := Kit.paint(Color(0.12, 0.3, 0.52), 0.4)
	for x: float in [-0.75, 0.0, 0.75]:
		kit.box(Vector3(x, 0, -0.2), Vector3(0.05, 1.05, 0.06), frame)
		kit.box(Vector3(x, 0, 0.02), Vector3(0.05, 0.04, 0.4), frame)
		for y: float in [0.3, 0.58, 0.86]:
			kit.box(Vector3(x, y, 0.0), Vector3(0.04, 0.03, 0.36), Kit.paint(Kit.YELLOW, 0.4))
	var woods := [Color(0.86, 0.66, 0.42), Color(0.6, 0.4, 0.24), Color(0.92, 0.76, 0.54), Color(0.74, 0.52, 0.31)]
	for level in 4:
		var base: float = [0.04, 0.33, 0.61, 0.89][level]
		for i in 4 if level < 3 else 2:
			for j in 5:
				var long := 1.75 - ((i * 7 + j * 3 + level) % 5) * 0.06
				kit.box(Vector3(((i + j) % 3 - 1) * 0.02, base + i * 0.03, -0.13 + j * 0.066), Vector3(long, 0.026, 0.06), Kit.wood(woods[level]))


static func _shelving(kit: Kit) -> void:
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.16, 0.16]:
			kit.box(Vector3(x, 0, z), Vector3(0.035, 1.05, 0.035), Kit.paint(Color(0.12, 0.3, 0.52), 0.4))
	for level in 4:
		var y: float = 0.06 + level * 0.32
		kit.box(Vector3(0, y, 0.16), Vector3(1.2, 0.04, 0.025), Kit.paint(Color(0.9, 0.42, 0.05), 0.4))
		kit.box(Vector3(0, y + 0.03, 0), Vector3(1.2, 0.012, 0.34), Kit.metal())
		if level == 3:
			continue
		for i in 4:
			var pick := (level * 5 + i * 3) % 7
			if pick == 6:
				continue
			var at := Vector3(-0.44 + i * 0.29, y + 0.042, 0)
			if pick % 3 == 0:
				kit.box(at, Vector3(0.22, 0.12, 0.26), Kit.paint([Color(0.1, 0.35, 0.6), Color(0.75, 0.15, 0.1), Color(0.2, 0.5, 0.25)][pick / 3 % 3]))
			else:
				kit.box(at, Vector3(0.23, 0.14 + (pick % 2) * 0.05, 0.26), Kit.paint(Color(0.72, 0.52, 0.32), 0.95))
				kit.box(at + Vector3(0, 0.03, 0.131), Vector3(0.07, 0.05, 0.001), Kit.paint(Color(0.92, 0.92, 0.9)))


static func _forklift(kit: Kit) -> void:
	var yellow := Kit.paint(Color(0.95, 0.6, 0.03), 0.3)
	var dark := Kit.paint(Kit.DARK)
	kit.box(Vector3(-0.08, 0.08, 0), Vector3(0.5, 0.16, 0.34), yellow)
	kit.box(Vector3(-0.27, 0.1, 0), Vector3(0.16, 0.24, 0.32), yellow)
	kit.box(Vector3(-0.1, 0.24, 0), Vector3(0.16, 0.05, 0.18), dark)
	kit.box(Vector3(-0.18, 0.27, 0), Vector3(0.04, 0.14, 0.18), dark)
	for x: float in [-0.24, 0.12]:
		for z: float in [-0.17, 0.17]:
			kit.cylinder(Vector3(x, 0.085, z), 0.085, 0.07, Kit.paint(Kit.RUBBER, 0.9), "z")
			kit.cylinder(Vector3(x, 0.085, z), 0.04, 0.075, Kit.metal(), "z")
	for x: float in [-0.22, 0.12]:
		for z: float in [-0.14, 0.14]:
			kit.rod(Vector3(x, 0.24, z), Vector3(x * 0.85, 0.66, z), 0.013, dark)
	for i in 5:
		kit.box(Vector3(-0.17 + i * 0.065, 0.66, 0), Vector3(0.02, 0.018, 0.3), dark)
	for z: float in [-0.08, 0.08]:
		kit.box(Vector3(0.21, 0.03, z), Vector3(0.035, 0.74, 0.03), dark)
		kit.box(Vector3(0.37, 0.03, z), Vector3(0.3, 0.016, 0.045), Kit.metal(Color(0.45, 0.46, 0.48)))
	kit.box(Vector3(0.235, 0.05, 0), Vector3(0.02, 0.16, 0.26), dark)
	kit.rod(Vector3(0.05, 0.24, 0), Vector3(-0.01, 0.36, 0), 0.01, dark)
	kit.sphere(Vector3(-0.1, 0.7, 0), 0.025, Kit.glow(Color(1.0, 0.5, 0.05), 1.0))


## Bir hücrelik duvar: iç yüzü +z'ye (right) ya da +x'e (left) bakar. Orijin iç yüzün altı.
static func wall(root: Node3D, kind: String, left: bool) -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	if left:
		holder.rotation_degrees.y = 90.0
	var kit := Kit.new(holder)
	var height := 1.85
	var siding := Kit.paint(Color(0.74, 0.77, 0.79), 0.6)
	kit.box(Vector3(0, 0, -0.07), Vector3(1.0, height, 0.05), siding)
	for i in 10:
		kit.box(Vector3(-0.45 + i * 0.1, 0.55, -0.04), Vector3(0.05, height - 0.55, 0.018), siding)
	kit.box(Vector3(0, 0, -0.03), Vector3(1.0, 0.55, 0.05), Kit.paint(Color(0.56, 0.57, 0.56), 0.9))
	kit.box(Vector3(0, 0.55, -0.025), Vector3(1.0, 0.025, 0.065), Kit.paint(Color(0.42, 0.43, 0.43)))
	kit.box(Vector3(0, 0.0, -0.002), Vector3(1.0, 0.1, 0.006), Kit.paint(Color(0.9, 0.62, 0.05), 0.6))
	kit.box(Vector3(0, height, -0.06), Vector3(1.0, 0.05, 0.12), Kit.metal(Color(0.3, 0.32, 0.34)))
	# Kablo tavası ve boru hattı bütün duvar boyunca sürer.
	kit.cylinder(Vector3(0, 1.62, 0.08), 0.075, 1.0, Kit.metal(Color(0.76, 0.78, 0.8), 0.4), "x")
	kit.cylinder(Vector3(0.0, 1.62, 0.08), 0.08, 0.02, Kit.metal(Color(0.6, 0.62, 0.64)), "x")
	kit.cylinder(Vector3(0, 1.44, 0.02), 0.018, 1.0, Kit.paint(Color(0.88, 0.62, 0.05)), "x")
	if kind == "window":
		var glass := Kit.glow(Color(0.62, 0.82, 0.95), 0.75)
		kit.box(Vector3(0, 0.78, -0.03), Vector3(0.84, 0.52, 0.04), Kit.metal(Color(0.24, 0.26, 0.28)))
		for i in 3:
			for j in 2:
				kit.box(Vector3(-0.26 + i * 0.26, 0.81 + j * 0.24, -0.02), Vector3(0.235, 0.215, 0.035), glass)
	elif kind == "column":
		var steel := Kit.paint(Color(0.2, 0.34, 0.46), 0.5)
		kit.box(Vector3(0, 0, 0.0), Vector3(0.13, height, 0.015), steel)
		kit.box(Vector3(0, 0, 0.04), Vector3(0.02, height, 0.08), steel)
		kit.box(Vector3(0, 0, 0.08), Vector3(0.13, height, 0.015), steel)
		for i in 5:
			var color := Kit.YELLOW if i % 2 == 0 else Kit.DARK
			kit.box(Vector3(0, i * 0.06, 0.085), Vector3(0.134, 0.06, 0.012), Kit.paint(color))


static func truck(root: Node3D) -> void:
	var kit := Kit.new(root)
	var white := Kit.paint(Color(0.93, 0.93, 0.91), 0.35)
	var blue := Kit.paint(Color(0.06, 0.25, 0.5), 0.25)
	kit.box(Vector3(0, 0.12, 1.35), Vector3(0.6, 0.06, 2.6), Kit.paint(Kit.DARK))
	kit.box(Vector3(0, 0.18, 0.95), Vector3(0.84, 0.74, 1.9), white)
	for i in 9:
		kit.box(Vector3(0.421, 0.2, 0.1 + i * 0.21), Vector3(0.008, 0.7, 0.012), white)
	kit.box(Vector3(0.424, 0.46, 0.95), Vector3(0.004, 0.13, 1.88), Kit.paint(Color(0.75, 0.12, 0.08)))
	kit.box(Vector3(0, 0.92, 0.95), Vector3(0.86, 0.02, 1.92), Kit.metal(Color(0.7, 0.72, 0.73)))
	# Kabin.
	kit.box(Vector3(0, 0.16, 2.3), Vector3(0.8, 0.32, 0.72), blue)
	kit.box(Vector3(0, 0.48, 2.25), Vector3(0.78, 0.3, 0.6), blue)
	var glass := Kit.paint(Color(0.12, 0.18, 0.23), 0.05)
	kit.box(Vector3(0, 0.51, 2.545), Vector3(0.7, 0.22, 0.02), glass)
	kit.box(Vector3(0.385, 0.51, 2.3), Vector3(0.02, 0.2, 0.36), glass)
	kit.box(Vector3(0, 0.2, 2.665), Vector3(0.6, 0.12, 0.01), Kit.paint(Kit.DARK))
	kit.box(Vector3(0, 0.1, 2.66), Vector3(0.82, 0.08, 0.05), Kit.metal(Color(0.5, 0.52, 0.54)))
	for x: float in [-0.31, 0.31]:
		kit.box(Vector3(x, 0.24, 2.665), Vector3(0.11, 0.07, 0.015), Kit.glow(Color(1.0, 0.96, 0.8), 0.9))
		kit.rod(Vector3(x * 1.3, 0.6, 2.55), Vector3(x * 1.55, 0.6, 2.58), 0.008, Kit.paint(Kit.DARK))
		kit.box(Vector3(x * 1.55, 0.52, 2.58), Vector3(0.05, 0.14, 0.02), Kit.paint(Kit.DARK))
	for z: float in [0.35, 0.68, 2.3]:
		for x: float in [-0.36, 0.36]:
			kit.cylinder(Vector3(x, 0.14, z), 0.14, 0.13, Kit.paint(Kit.RUBBER, 0.9), "x")
			kit.cylinder(Vector3(x, 0.14, z), 0.075, 0.14, Kit.metal(), "x")


static func tree(root: Node3D, variant: int) -> void:
	var kit := Kit.new(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + variant
	var trunk := Kit.wood(Color(0.36, 0.26, 0.18))
	kit.cylinder(Vector3(0, 0.2, 0), 0.05, 0.42, trunk, "y", 0.032)
	if variant == 3:
		# Çam.
		for i in 7:
			var y := 0.24 + i * 0.13
			var green := Color(0.1, 0.26 + i * 0.012, 0.13)
			for j in 14:
				var angle := TAU * j / 14.0 + i * 0.4
				var reach := 0.32 - i * 0.043
				var tip := Vector3(cos(angle) * reach, y - 0.05, sin(angle) * reach)
				kit.rod(Vector3(0, y + 0.1, 0), tip, 0.035 - i * 0.003, Kit.paint(green, 0.95))
		return
	for i in 4:
		var angle := TAU * i / 4.0 + variant
		kit.rod(Vector3(0, 0.34, 0), Vector3(cos(angle) * 0.16, 0.58, sin(angle) * 0.16), 0.018, trunk)
	var base: Color = [Color(0.2, 0.36, 0.1), Color(0.28, 0.42, 0.12), Color(0.16, 0.31, 0.11)][variant]
	for i in 230:
		var direction := Vector3(rng.randfn(), rng.randfn() * 0.85, rng.randfn()).normalized()
		var at := Vector3(0, 0.68, 0) + direction * rng.randf_range(0.17, 0.31)
		var shade := rng.randf_range(0.82, 1.2)
		var color := Color(base.r * shade, base.g * shade, base.b * shade)
		kit.sphere(at, rng.randf_range(0.03, 0.062), Kit.paint(_snap(color), 0.95), 0.8)


## Benzer yeşiller aynı malzemeyi paylaşsın.
static func _snap(color: Color) -> Color:
	return Color(snappedf(color.r, 0.03), snappedf(color.g, 0.03), snappedf(color.b, 0.03))


static func _gable(kit: Kit, size: Vector3, rise: float, material: Material, wall_material: Material) -> void:
	# Beşik çatı; mahya uzun kenar boyunca. Alt kenar size.y yüksekliğinde.
	var along_x := size.x >= size.z
	var span := size.z if along_x else size.x
	var long := (size.x if along_x else size.z) + 0.16
	var slope := sqrt(pow(span / 2.0, 2) + rise * rise) + 0.12
	var angle := rad_to_deg(atan2(rise, span / 2.0))
	for side: float in [-1.0, 1.0]:
		var mid := Vector3(0, size.y + rise / 2.0 - 0.02, side * (span / 4.0 + 0.03))
		var holder := Node3D.new()
		kit.root.add_child(holder)
		if not along_x:
			holder.rotation_degrees.y = 90.0
		var part := Kit.new(holder)
		part.box(mid, Vector3(long, 0.045, slope), material, Vector3(side * angle, 0, 0))
		var rows := int(slope / 0.09)
		for i in rows:
			var t := (i + 0.5) / rows - 0.5
			var down := Vector3(0, -sin(deg_to_rad(angle)) * t * slope, side * cos(deg_to_rad(angle)) * t * slope)
			part.box(mid + down + Vector3(0, 0.03, 0), Vector3(long, 0.022, 0.03), material, Vector3(side * angle, 0, 0))
	var prism := PrismMesh.new()
	prism.size = Vector3(span, rise, (size.x if along_x else size.z) - 0.02)
	kit.add(prism, Vector3(0, size.y + rise / 2.0, 0), wall_material, Vector3(0, 90 if along_x else 0, 0))


static func house(root: Node3D, cells: Vector2i, variant: int) -> void:
	var kit := Kit.new(root)
	var size := Vector3(cells.x - 0.15, 0.85, cells.y - 0.15)
	var wall_color: Color = [Color(0.88, 0.8, 0.66), Color(0.84, 0.84, 0.8), Color(0.8, 0.62, 0.48)][variant]
	var roof_color: Color = [Color(0.56, 0.2, 0.12), Color(0.36, 0.22, 0.18), Color(0.3, 0.33, 0.37)][variant]
	var plaster := Kit.paint(wall_color, 0.95)
	kit.box(Vector3.ZERO, Vector3(size.x + 0.04, 0.08, size.z + 0.04), Kit.paint(Color(0.45, 0.44, 0.42), 0.95))
	kit.box(Vector3.ZERO, size, plaster)
	_gable(kit, size, 0.48, Kit.paint(roof_color, 0.85), plaster)
	kit.box(Vector3(-size.x * 0.22, 1.05, -size.z * 0.1), Vector3(0.16, 0.42, 0.16), Kit.paint(Color(0.5, 0.26, 0.2), 0.95))
	for i in cells.x:
		var x := -size.x / 2.0 + (i + 0.5) * size.x / cells.x
		if i == 0:
			kit.box(Vector3(x, 0.02, size.z / 2.0), Vector3(0.3, 0.58, 0.03), Kit.paint(Color(0.92, 0.91, 0.88)))
			kit.box(Vector3(x, 0.02, size.z / 2.0 + 0.01), Vector3(0.24, 0.54, 0.025), Kit.wood(Color(0.4, 0.24, 0.14)))
			kit.box(Vector3(x, 0, size.z / 2.0 + 0.1), Vector3(0.42, 0.04, 0.2), Kit.paint(Color(0.6, 0.59, 0.56)))
		else:
			_window(kit, Vector3(x, 0.32, size.z / 2.0), false)
	for i in cells.y:
		_window(kit, Vector3(size.x / 2.0, 0.32, -size.z / 2.0 + (i + 0.5) * size.z / cells.y), true)


static func _window(kit: Kit, at: Vector3, side: bool) -> void:
	var frame := Kit.paint(Color(0.93, 0.92, 0.89))
	var glass := Kit.paint(Color(0.2, 0.3, 0.38), 0.05)
	var turn := func(v: Vector3) -> Vector3: return Vector3(v.z, v.y, v.x) if side else v
	kit.box(at, turn.call(Vector3(0.36, 0.34, 0.04)), frame)
	for s: float in [-0.08, 0.08]:
		kit.box(at + turn.call(Vector3(s, 0.03, 0.012)), turn.call(Vector3(0.135, 0.28, 0.03)), glass)
	kit.box(at + turn.call(Vector3(0, -0.02, 0.03)), turn.call(Vector3(0.4, 0.025, 0.07)), frame)


static func store(root: Node3D) -> void:
	var kit := Kit.new(root)
	var size := Vector3(5.0, 1.12, 4.0)
	var plaster := Kit.paint(Color(0.88, 0.85, 0.78), 0.9)
	var brick := Kit.paint(Color(0.55, 0.28, 0.2), 0.95)
	var frame := Kit.metal(Color(0.16, 0.17, 0.18))
	var front := size.z / 2.0
	kit.box(Vector3.ZERO, size, plaster)
	kit.box(Vector3.ZERO, Vector3(size.x + 0.03, 0.14, size.z + 0.03), brick)
	_gable(kit, size, 0.55, Kit.paint(Color(0.26, 0.29, 0.33), 0.6), plaster)
	# Vitrinler: içeride aydınlık teşhir ve mobilya.
	for i in 5:
		var x := -2.0 + i
		kit.box(Vector3(x, 0.0 if i == 2 else 0.12, front), Vector3(0.88, 0.72 if i == 2 else 0.6, 0.05), frame)
		if i == 2:
			for s: float in [-0.21, 0.21]:
				kit.box(Vector3(x + s, 0.03, front + 0.01), Vector3(0.38, 0.65, 0.04), Kit.paint(Color(0.2, 0.3, 0.36), 0.05))
				kit.box(Vector3(x + s * 0.25, 0.28, front + 0.035), Vector3(0.02, 0.16, 0.02), Kit.metal())
		else:
			kit.box(Vector3(x, 0.15, front + 0.004), Vector3(0.82, 0.54, 0.045), Kit.glow(Color(0.95, 0.82, 0.58), 0.55))
			var shade := Kit.wood([Color(0.4, 0.22, 0.12), Color(0.55, 0.34, 0.2)][i % 2])
			kit.box(Vector3(x - 0.12, 0.17, front + 0.012), Vector3(0.26, 0.14 + (i % 3) * 0.08, 0.045), shade)
			kit.box(Vector3(x + 0.2, 0.17, front + 0.012), Vector3(0.16, 0.3 - (i % 2) * 0.12, 0.045), shade)
	for i in 6:
		kit.box(Vector3(-2.5 + i * 1.0, 0, front + 0.01), Vector3(0.1, size.y, 0.06), brick)
	# Tente.
	for i in 20:
		var color := Color(0.72, 0.13, 0.1) if i % 2 == 0 else Color(0.94, 0.91, 0.84)
		kit.box(Vector3(-2.375 + i * 0.25, 0.72, front + 0.17), Vector3(0.25, 0.02, 0.36), Kit.paint(color, 0.95), Vector3(22, 0, 0))
	# Tabela.
	kit.box(Vector3(0, 0.84, front + 0.03), Vector3(3.6, 0.26, 0.06), Kit.paint(Color(0.62, 0.09, 0.07), 0.4))
	var text := TextMesh.new()
	text.text = "MAĞAZA"
	text.font = ThemeDB.fallback_font
	text.font_size = 48
	text.pixel_size = 0.0047
	text.depth = 0.03
	kit.add(text, Vector3(0, 0.965, front + 0.075), Kit.glow(Color(1.0, 0.97, 0.9), 0.5))
	for i in 3:
		_window(kit, Vector3(size.x / 2.0, 0.42, -1.2 + i * 1.2), true)
	kit.box(Vector3(1.4, 1.5, -0.6), Vector3(0.4, 0.22, 0.3), Kit.metal(Color(0.75, 0.76, 0.78)))
