class_name ArtWorkerModel
extends RefCounted
## Çalışan karakteri: +z yönüne bakar. Gömlek, saç ve ten beyaza yakındır; oyunda her kişinin
## rengiyle boyanır (maske: kırmızı = gömlek, yeşil = saç, mavi = ten).

const Kit := preload("res://tools/art/model_kit.gd")
const WHITE := Color(0.9, 0.9, 0.9)
## Kareler sırayla: duruş, 8 yürüyüş, 4 çalışma, 8 taşıyarak yürüyüş, mola, taşıyarak duruş.
const FRAMES := 23
## Tezgah başındaki kareler: 8 kare birinci hareket, 8 kare ikinci hareket (StationWork.action).
const WORK_FRAMES := 16
const UPPER_ARM := 0.105
const FOREARM := 0.1
const THIGH := 0.135
const SHIN := 0.13
## Oyundaki ölçekler ve çalışanın makineye uzaklığı: eller makinenin üstüne tam otursun.
const STATION_SCALE := 1.15
const WORKER_SCALE := 1.3
const STAND_Z := 0.53

var _kit: Kit
var _mask := false
## Çalışma duruşu: ellerin yeri (sol, sağ); boşsa kollar açıyla sallanır.
var _hands: Array[Vector3] = []
var _forward := 0.0


static func build(root: Node3D, frame: int, away: bool, mask: bool) -> void:
	var model := ArtWorkerModel.new()
	model._mask = mask
	var holder := Node3D.new()
	root.add_child(holder)
	# Arkadan görünüm: ekranda sol-yukarı (-x) bakar.
	holder.rotation_degrees.y = -90.0 if away else 0.0
	model._kit = Kit.new(holder)
	model._pose(frame)


static func build_work(root: Node3D, station: String, frame: int, mask: bool) -> void:
	var model := ArtWorkerModel.new()
	model._mask = mask
	var holder := Node3D.new()
	root.add_child(holder)
	holder.rotation_degrees.y = -90.0
	model._kit = Kit.new(holder)
	model._work_pose(station, frame / 8, (frame % 8) / 8.0)


## Makine ölçüsündeki noktanın çalışan modelindeki yeri; x çalışanın durduğu yere göredir.
static func _on(x: float, y: float, z: float) -> Vector3:
	return Vector3(
		x * STATION_SCALE, y * STATION_SCALE, STAND_Z - z * STATION_SCALE
	) / WORKER_SCALE


## İki elle itme: ileri sürer, elleri kaldırıp geri alır.
func _push(from: float, to: float, y: float, z: float, p: float) -> void:
	var x := lerpf(from, to, p / 0.7) if p < 0.7 else lerpf(to, from, (p - 0.7) / 0.3)
	var lift := 0.0 if p < 0.7 else sin((p - 0.7) / 0.3 * PI) * 0.05
	_hands = [_on(x - 0.07, y + lift, z), _on(x + 0.07, y + lift, z)]


## Yeni parçayı tezgaha koyma.
func _place(y: float, z: float, p: float) -> void:
	var lift := 0.05 + 0.05 * cos(TAU * p)
	_hands = [_on(-0.12, y + lift, z), _on(0.12, y + lift, z)]


## Bir el yüzeyde daire çizer, diğeri dayanır.
func _wipe(y: float, z: float, p: float) -> void:
	var turn := TAU * p
	_hands = [_on(-0.08, y, z), _on(0.05 + cos(turn) * 0.06, y, z - 0.02 + sin(turn) * 0.03)]


func _work_pose(station: String, action: int, p: float) -> void:
	var turn := TAU * p
	var lean := 28.0
	_forward = 0.06
	match station:
		"saw":
			if action == 0:
				_place(0.31, 0.24, p)
			else:
				_push(-0.12, 0.1, 0.305, 0.24, p)
				lean = 28.0 + sin(turn) * 3.0
		"sander":
			if action == 0:
				_push(-0.1, 0.04, 0.27, 0.2, p)
			else:
				_wipe(0.27, 0.18, p)
		"panel_saw":
			if action == 0:
				_place(0.31, 0.3, p)
			else:
				_push(-0.12, 0.1, 0.31, 0.33, p)
		"edge_bander":
			if action == 0:
				_push(-0.1, 0.05, 0.29, 0.2, p)
			else:
				_wipe(0.29, 0.2, p)
		"assembly":
			lean = 20.0
			if action == 0:
				# Çekiç yavaş kalkar, hızlı iner.
				var raised := p / 0.65 if p < 0.65 else 1.0 - (p - 0.65) / 0.35
				_hands = [_on(-0.03, 0.34, 0.2), _on(0.1, 0.4 + raised * 0.16, 0.22)]
				var angle := deg_to_rad(-15.0 + raised * 85.0)
				_hammer(_hands[1], Vector3(0.1, sin(angle), cos(angle)).normalized())
			else:
				var press := absf(sin(turn)) * 0.03
				_hands = [_on(-0.03, 0.34, 0.2), _on(0.11, 0.42, 0.25 - press)]
				_drill(_hands[1])
		"paint_booth":
			lean = 10.0
			# Bu yol StationWork.spray_hand ile aynıdır: boya sisi tabancanın ucundan çıksın.
			var aim := Vector2(sin(turn) * 0.12, 0.0) if action == 0 else Vector2(0.0, sin(turn) * 0.1)
			_hands = [_on(-0.12, 0.36, 0.4), _on(0.03 + aim.x, 0.5 + aim.y, 0.32)]
			_spray_gun(_hands[1])
		"upholstery":
			if action == 0:
				var feed := sin(turn) * 0.025
				_hands = [_on(-0.02, 0.31, 0.2 + feed), _on(0.13, 0.31, 0.2 + feed)]
			else:
				var tap := absf(sin(turn)) * 0.05
				_hands = [_on(-0.1, 0.34, 0.2), _on(0.07 + sin(turn * 0.5) * 0.04, 0.38 + tap, 0.2)]
				_drill(_hands[1])
		"cnc":
			if action == 0:
				# Kumanda kutusu elde; diğer el tuşlara basar.
				lean = 8.0
				var tap := maxf(sin(turn * 2.0), 0.0) * 0.025
				_hands = [Vector3(-0.04, 0.4, 0.2), Vector3(0.035, 0.425 + tap, 0.2)]
				_kit.box(Vector3(-0.005, 0.395, 0.215), Vector3(0.08, 0.02, 0.06), _part("", Kit.YELLOW))
			else:
				var sweep := sin(turn) * 0.09
				_hands = [_on(-0.12, 0.27, 0.27), _on(0.06 + sweep, 0.27, 0.26)]
	_work_legs()
	_body(-0.012, lean, Vector2.ZERO, Vector2.ZERO)


func _hammer(hand: Vector3, direction: Vector3) -> void:
	var tip := hand + direction * 0.12
	var side := direction.cross(Vector3.RIGHT).normalized()
	_kit.rod(hand - direction * 0.03, tip, 0.009, _part("", Color(0.6, 0.38, 0.18)))
	_kit.rod(tip - side * 0.03, tip + side * 0.035, 0.018, _part("", Color(0.35, 0.37, 0.4), 0.3))


func _drill(hand: Vector3) -> void:
	var body := hand + Vector3(0, 0.03, 0)
	_kit.rod(body + Vector3(0, 0, -0.03), body + Vector3(0, 0, 0.06), 0.02, _part("", Kit.YELLOW))
	_kit.rod(body + Vector3(0, 0, 0.06), body + Vector3(0, 0, 0.11), 0.006, _part("", Kit.STEEL, 0.3))
	_kit.box(hand + Vector3(0, -0.05, 0), Vector3(0.03, 0.03, 0.045), _part("", Kit.DARK))


func _spray_gun(hand: Vector3) -> void:
	var body := hand + Vector3(0, 0.03, 0)
	_kit.rod(body + Vector3(0, 0, -0.01), body + Vector3(0, 0, 0.07), 0.013, _part("", Kit.STEEL, 0.3))
	_kit.cylinder(body + Vector3(0, 0.035, 0.02), 0.022, 0.045, _part("", Color(0.5, 0.26, 0.12), 0.3))


## İki kemikli uzuv: hedefe uzanan eklemin (dirsek, diz) yeri.
static func _joint(from: Vector3, to: Vector3, upper: float, lower: float, pole: Vector3) -> Vector3:
	var span := from.distance_to(to)
	var direction := (to - from).normalized()
	var along := (upper * upper - lower * lower + span * span) / (2.0 * span)
	var out := sqrt(maxf(upper * upper - along * along, 0.0))
	return from + direction * along + (pole - direction * pole.dot(direction)).normalized() * out


## Uzvun boyu yetmezse hedef en uzak noktaya çekilir.
static func _reach(from: Vector3, to: Vector3, length: float) -> Vector3:
	return from + (to - from).limit_length(length - 0.002)


## Bir ayak önde, dizler hafif kırık.
func _work_legs() -> void:
	var pants := _part("", Color(0.13, 0.17, 0.26))
	var shoe := _part("", Color(0.1, 0.08, 0.07), 0.5)
	for side: float in [-1.0, 1.0]:
		var hip := Vector3(side * 0.038, 0.283, _forward)
		var foot := Vector3(side * 0.055, 0.035, _forward + (0.05 if side < 0.0 else -0.08))
		var ankle := _reach(hip, foot, THIGH + SHIN)
		var knee := _joint(hip, ankle, THIGH, SHIN, Vector3(0, 0, 1))
		_limb(hip, knee, 0.036, pants)
		_limb(knee, ankle, 0.03, pants)
		var sole := Vector3(ankle.x, maxf(ankle.y - 0.035, 0.0), ankle.z + 0.018)
		_kit.box(sole, Vector3(0.052, 0.04, 0.095), shoe)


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
	var hips := Vector3(0, 0.3 + bob, _forward)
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
		var elbow := _swing(shoulder, angle, UPPER_ARM)
		var hand := _swing(elbow, angle + bend, FOREARM)
		if not _hands.is_empty():
			hand = _reach(shoulder, _hands[0 if side < 0.0 else 1], UPPER_ARM + FOREARM)
			elbow = _joint(shoulder, hand, UPPER_ARM, FOREARM, Vector3(side * 0.6, -0.4, -0.4))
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
