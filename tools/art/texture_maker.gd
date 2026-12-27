class_name ArtTextureMaker
extends RefCounted
## Zeminler için kenarları birbirine uyan (döşenebilir) dokular üretir.

const SIZE := 512


static func names() -> Array[String]:
	return ["concrete", "grass", "asphalt", "paving", "wood"]


static func make(name: String) -> Image:
	match name:
		"concrete":
			return _concrete()
		"grass":
			return _grass()
		"asphalt":
			return _asphalt()
		"wood":
			return _wood()
	return _paving()


## Suntanın üst yüzü: açık gri damar (rengi oyunda verilir), u boyunca uzar.
static func _wood() -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.02
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var grain := noise.get_noise_2d(x * 0.5, y * 9.0) * 0.26
			var broad := noise.get_noise_2d(x * 0.3 + 900.0, y * 2.0) * 0.18
			var v := clampf(0.92 + grain + broad, 0.0, 1.0)
			image.set_pixel(x, y, Color(v, v * 0.985, v * 0.96))
	return image


static func _noise(seed_value: int, frequency: float, octaves := 4) -> PackedByteArray:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	var image := noise.get_seamless_image(SIZE, SIZE)
	image.convert(Image.FORMAT_L8)
	return image.get_data()


static func _blend(base: Color, layers: Array, speckle: float, seed_value: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for i in SIZE * SIZE:
		var v := 1.0 + rng.randf_range(-speckle, speckle)
		for layer in layers:
			v += (layer[0][i] / 255.0 - 0.5) * layer[1]
		image.set_pixel(i % SIZE, i / SIZE, Color(base.r * v, base.g * v, base.b * v))
	return image


static func _concrete() -> Image:
	var image := _blend(
		Color(0.61, 0.62, 0.61), [[_noise(1, 0.006), 0.13], [_noise(2, 0.04), 0.1]], 0.025, 3
	)
	# Birkaç eski yağ lekesi.
	var stains := _noise(8, 0.009, 2)
	for i in SIZE * SIZE:
		var dark := clampf((stains[i] / 255.0 - 0.8) * 1.2, 0.0, 0.1)
		if dark > 0.0:
			var at := Vector2i(i % SIZE, i / SIZE)
			image.set_pixelv(at, image.get_pixelv(at).darkened(dark))
	return image


static func _grass() -> Image:
	var image := _blend(
		Color(0.3, 0.42, 0.17), [[_noise(5, 0.008), 0.45], [_noise(6, 0.05), 0.3]], 0.08, 7
	)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 16000:
		var at := Vector2(rng.randi() % SIZE, rng.randi() % SIZE)
		var lean := Vector2(rng.randf_range(-0.6, 0.6), -1.0)
		var tint := rng.randf_range(-0.22, 0.28)
		for step in rng.randi_range(3, 7):
			var p := Vector2i(posmod(int(at.x + lean.x * step), SIZE), posmod(int(at.y + lean.y * step), SIZE))
			var c := image.get_pixelv(p)
			image.set_pixelv(p, c.lightened(tint * 0.5) if tint > 0.0 else c.darkened(-tint))
	return image


static func _asphalt() -> Image:
	return _blend(
		Color(0.235, 0.24, 0.25), [[_noise(12, 0.008), 0.25], [_noise(13, 0.2, 2), 0.25]], 0.13, 14
	)


static func _paving() -> Image:
	var image := _blend(
		Color(0.64, 0.61, 0.56), [[_noise(15, 0.01), 0.16], [_noise(16, 0.08), 0.1]], 0.04, 17
	)
	var stone := 64
	for y in SIZE:
		for x in SIZE:
			var row := y / stone
			var shifted := (x + (stone / 2 if row % 2 == 1 else 0)) % SIZE
			var c := image.get_pixel(x, y)
			if y % stone < 3 or shifted % stone < 3:
				image.set_pixel(x, y, c.darkened(0.28))
			else:
				var tone := float((shifted / stone * 37 + row * 53) % 11) / 11.0 - 0.5
				image.set_pixel(x, y, c.lightened(tone * 0.14) if tone > 0 else c.darkened(-tone * 0.14))
	return image
