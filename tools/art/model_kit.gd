class_name ArtModelKit
extends RefCounted
## Görsel üretim aracı için küçük 3B parça kutusu: kutu, silindir, küre ve dokulu malzemeler.
## Birim: 1.0 = bir atölye hücresi (yaklaşık 2,8 m). x sağ-aşağı, z sol-aşağı, y yukarı.

const STEEL := Color(0.62, 0.65, 0.68)
const DARK := Color(0.13, 0.14, 0.16)
const RUBBER := Color(0.06, 0.06, 0.07)
const PINE := Color(0.86, 0.66, 0.42)
const OAK := Color(0.6, 0.4, 0.22)
const YELLOW := Color(0.95, 0.68, 0.06)

static var _wood: Texture2D
static var _grit: Texture2D
static var _materials := {}

var root: Node3D
var _base: Node3D


func _init(p_root: Node3D) -> void:
	root = p_root
	_base = p_root


## Bundan sonraki parçalar ayrı bir katmana girer: oyunda işlenen parçanın önüne çizilir.
## Boş ad ana katmana döner.
func layer(name: String) -> void:
	root = _base
	if name == "":
		return
	if not _base.has_node(name):
		var node := Node3D.new()
		node.name = name
		_base.add_child(node)
	root = _base.get_node(name)


static func paint(color: Color, roughness := 0.45, metallic := 0.0) -> StandardMaterial3D:
	return _material(color, roughness, metallic, _grit_texture(), 1.5)


static func metal(color := STEEL, roughness := 0.35) -> StandardMaterial3D:
	return _material(color, roughness, 0.55, _grit_texture(), 1.5)


static func wood(color := PINE) -> StandardMaterial3D:
	return _material(color, 0.75, 0.0, _wood_texture(), 2.2)


static func glow(color: Color, energy := 1.5) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.emission_enabled = true
	result.emission = color
	result.emission_energy_multiplier = energy
	return result


static func _material(
	color: Color, roughness: float, metallic: float, texture: Texture2D, scale: float
) -> StandardMaterial3D:
	var key := [color, roughness, metallic, texture]
	if _materials.has(key):
		return _materials[key]
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	result.metallic = metallic
	result.albedo_texture = texture
	result.uv1_triplanar = true
	result.uv1_scale = Vector3.ONE * scale
	_materials[key] = result
	return result


## Ağaç damarı: x boyunca uzayan çizgiler.
static func _wood_texture() -> Texture2D:
	if _wood == null:
		var noise := FastNoiseLite.new()
		noise.seed = 4
		noise.frequency = 0.02
		var image := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				var grain := noise.get_noise_2d(x * 0.35, y * 7.0)
				var broad := noise.get_noise_2d(x * 0.2 + 900.0, y * 1.6)
				var v := clampf(0.88 + grain * 0.28 + broad * 0.2, 0.0, 1.0)
				image.set_pixel(x, y, Color(v, v * 0.985, v * 0.96))
		image.generate_mipmaps()
		_wood = ImageTexture.create_from_image(image)
	return _wood


## Boyalı ve metal yüzeylerde hafif kir ve aşınma.
static func _grit_texture() -> Texture2D:
	if _grit == null:
		var noise := FastNoiseLite.new()
		noise.seed = 11
		noise.frequency = 0.012
		noise.fractal_octaves = 5
		var image := Image.create(256, 256, false, Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				var v := clampf(0.95 + noise.get_noise_2d(x, y) * 0.09, 0.0, 1.0)
				image.set_pixel(x, y, Color(v, v, v))
		image.generate_mipmaps()
		_grit = ImageTexture.create_from_image(image)
	return _grit


func add(mesh: Mesh, at: Vector3, material: Material, degrees := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation_degrees = degrees
	root.add_child(node)
	return node


## Tabanı at noktasında duran kutu (at.y = altı).
func box(at: Vector3, size: Vector3, material: Material, degrees := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(mesh, at + Vector3(0, size.y / 2.0, 0), material, degrees)


## Merkezi at noktasında silindir; axis: "x", "y" ya da "z".
func cylinder(
	at: Vector3, radius: float, length: float, material: Material, axis := "y", top_radius := -1.0
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = length
	mesh.radial_segments = 32
	var turn := {"x": Vector3(0, 0, 90), "y": Vector3.ZERO, "z": Vector3(90, 0, 0)}
	return add(mesh, at, material, turn[axis])


func sphere(at: Vector3, radius: float, material: Material, squash := 1.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := add(mesh, at, material)
	node.scale.y = squash
	return node


## İki nokta arasında boru / çubuk.
func rod(from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 16
	var node := add(mesh, (from + to) / 2.0, material)
	var up := (to - from).normalized()
	if absf(up.dot(Vector3.UP)) < 0.999:
		node.quaternion = Quaternion(Vector3.UP, up)
	return node


## Noktalardan geçen esnek hortum.
func hose(points: Array[Vector3], radius: float, material: Material) -> void:
	var curve := Curve3D.new()
	for i in points.size():
		var before := points[maxi(i - 1, 0)]
		var after := points[mini(i + 1, points.size() - 1)]
		var tangent := (after - before) * 0.2
		curve.add_point(points[i], -tangent, tangent)
	var baked := curve.tessellate(4, 6)
	for i in range(1, baked.size()):
		rod(baked[i - 1], baked[i], radius, material)
		sphere(baked[i], radius, material)


## Dört ayaklı masa; boyut tablanın boyutu, height üst yüzün yüksekliği.
func table(at: Vector3, size: Vector3, height: float, top: Material, leg: Material, thick := 0.035) -> void:
	box(at + Vector3(0, height - size.y, 0), size, top)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var foot := Vector3(sx * (size.x / 2.0 - thick), 0, sz * (size.z / 2.0 - thick))
			box(at + foot, Vector3(thick, height - size.y, thick), leg)
