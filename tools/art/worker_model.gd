class_name ArtWorkerModel
extends RefCounted
## Çalışan karakteri: +z yönüne bakar. Gömlek, saç ve ten beyaza yakındır; oyunda her kişinin
## rengiyle boyanır (maske: kırmızı = gömlek, yeşil = saç, mavi = ten).

const Kit := preload("res://tools/art/model_kit.gd")
const WHITE := Color(0.9, 0.9, 0.9)
## Kareler sırayla: duruş, 8 yürüyüş, 4 çalışma, 8 taşıyarak yürüyüş, mola, taşıyarak duruş.
const FRAMES := 23

var _kit: Kit
var _mask := false


static func build(root: Node3D, frame: int, away: bool, mask: bool) -> void:
	var model := ArtWorkerModel.new()
	model._mask = mask
	var holder := Node3D.new()
	root.add_child(holder)
	# Arkadan görünüm: ekranda sol-yukarı (-x) bakar.
	holder.rotation_degrees.y = -90.0 if away else 0.0
	model._kit = Kit.new(holder)
	model._pose(frame)


func _pose(frame: int) -> void:
	var leg := 0.0
	var arms := Vector2(6, -6)
	var elbows := Vector2(12, 12)
	var lean := 0.0
	var bob := 0.0
	if frame >= 1 and frame <= 8 or frame >= 13 and frame <= 20:
		var phase := TAU * ((frame - 1) % 8 if frame <= 8 else (frame - 13)) / 8.0
		leg = sin(phase) * 30.0
		bob = absf(cos(phase)) * 0.012
		arms = Vector2(-sin(phase), sin(phase)) * 28.0
		elbows = Vector2(28, 28)
		lean = 4.0
	if frame >= 9 and frame <= 12:
		var phase := TAU * (frame - 9) / 4.0
		arms = Vector2(48.0 + sin(phase) * 12.0, 48.0 - sin(phase) * 12.0)
		elbows = Vector2(35, 35)
		lean = 12.0
	if frame >= 13 and frame <= 20 or frame == 22:
		arms = Vector2(38, 38)
		elbows = Vector2(52, 52)
	if frame == 21:
		arms = Vector2(4, 40)
		elbows = Vector2(10, 95)
	_legs(leg, bob)
	_body(bob, lean, arms, elbows)


func _part(kind: String, color: Color, roughness := 0.85) -> Material:
	if not _mask:
		return Kit.paint(color if kind == "" else WHITE, roughness)
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color = {
		"": Color.BLACK, "shirt": Color.RED, "hair": Color.GREEN, "skin": Color.BLUE
	}[kind]
	return flat


## Uzuv: uçları yuvarlak silindir.
func _limb(from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	_kit.rod(from, to, radius, material)
	_kit.sphere(from, radius, material)
	_kit.sphere(to, radius, material)


## Aşağı doğru sarkan uzvun ucu; açı öne (+z) doğrudur.
static func _swing(from: Vector3, degrees: float, length: float) -> Vector3:
	var a := deg_to_rad(degrees)
	return from + Vector3(0, -cos(a) * length, sin(a) * length)


func _legs(swing: float, bob: float) -> void:
	var pants := _part("", Color(0.13, 0.17, 0.26))
	for side: float in [-1.0, 1.0]:
		var hip := Vector3(side * 0.038, 0.295 + bob, 0)
		var angle := swing * side
		var knee := _swing(hip, angle, 0.135)
		var ankle := _swing(knee, angle - (26.0 if angle < 0.0 else 6.0) * absf(swing) / 30.0, 0.13)
		_limb(hip, knee, 0.036, pants)
		_limb(knee, ankle, 0.03, pants)
		var shoe := _part("", Color(0.1, 0.08, 0.07), 0.5)
		_kit.box(Vector3(ankle.x, maxf(ankle.y - 0.035, 0.0), ankle.z + 0.018), Vector3(0.052, 0.04, 0.095), shoe)


func _body(bob: float, lean: float, arms: Vector2, elbows: Vector2) -> void:
	var shirt := _part("shirt", WHITE)
	var skin := _part("skin", WHITE, 0.6)
	var hair := _part("hair", WHITE, 0.9)
	var hips := Vector3(0, 0.3 + bob, 0)
	var up := Vector3(0, cos(deg_to_rad(lean)), sin(deg_to_rad(lean)))
	var chest := hips + up * 0.15
	# Gövde: bel, göğüs, kemer ve önde iş önlüğü cebi.
	var waist := _kit.add(_capsule(0.062, 0.2), hips + up * 0.075, shirt, Vector3(lean, 0, 0))
	waist.scale = Vector3(1.05, 1.0, 0.78)
	var top := _kit.add(_capsule(0.07, 0.17), chest, shirt, Vector3(lean, 0, 0))
	top.scale = Vector3(1.18, 1.0, 0.82)
	var belt := _kit.cylinder(hips + up * 0.0, 0.066, 0.022, _part("", Color(0.22, 0.14, 0.08)))
	belt.scale = Vector3(1.05, 1.0, 0.8)
	_kit.box(hips + up * 0.12 + Vector3(0.03, 0, 0.056), Vector3(0.035, 0.035, 0.008), _part("", Color(0.75, 0.75, 0.72)))
	for side: float in [-1.0, 1.0]:
		var angle := arms.x if side < 0.0 else arms.y
		var bend := elbows.x if side < 0.0 else elbows.y
		var shoulder := chest + up * 0.05 + Vector3(side * 0.088, 0, 0)
		var elbow := _swing(shoulder, angle, 0.105)
		var hand := _swing(elbow, angle + bend, 0.1)
		_limb(shoulder, elbow, 0.029, shirt)
		_limb(elbow, elbow.lerp(hand, 0.35), 0.026, shirt)
		_limb(elbow.lerp(hand, 0.35), hand, 0.021, skin)
		_kit.sphere(hand, 0.027, skin)
	# Baş.
	var neck := chest + up * 0.085
	_limb(neck, neck + Vector3(0, 0.04, 0.004), 0.027, skin)
	var head := neck + Vector3(0, 0.088, 0.008)
	var skull := _kit.sphere(head, 0.062, skin, 1.12)
	skull.scale.x = 0.94
	var cap := _kit.sphere(head + Vector3(0, 0.014, -0.012), 0.066, hair, 1.02)
	cap.scale.z = 0.95
	_kit.sphere(head + Vector3(0, -0.004, 0.062), 0.012, skin)
	for side: float in [-1.0, 1.0]:
		_kit.sphere(head + Vector3(side * 0.06, -0.008, 0.002), 0.014, skin)
		_kit.sphere(head + Vector3(side * 0.024, 0.004, 0.055), 0.0085, _part("", Color(0.05, 0.04, 0.04), 0.2))


static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	return mesh
