class_name SpriteBank
extends RefCounted
## Üretilmiş görselleri (assets/art/sprites) ızgara noktasına göre çizer. Görseller iki kat
## çözünürlüktedir; konum payları SpriteManifest'ten gelir.

const FOLDER := "res://assets/art/sprites/"
const TILE_FOLDER := "res://assets/art/tiles/"
const PIXEL_SCALE := 0.5

static var _cache: Dictionary[String, Texture2D] = {}


static func texture(sprite: String) -> Texture2D:
	return _load(FOLDER + sprite + ".png")


static func tile(tile_name: String) -> Texture2D:
	return _load(TILE_FOLDER + tile_name + ".png")


## Görselin orijini (modelin yere değdiği orta nokta) at noktasına gelir.
static func draw(
	canvas: CanvasItem, sprite: String, at: Vector2, tint := Color.WHITE, size := 1.0
) -> void:
	var image := texture(sprite)
	var offset := SpriteManifest.OFFSETS[sprite]
	var rect := Rect2(at + offset * size, image.get_size() * PIXEL_SCALE * size)
	canvas.draw_texture_rect(image, rect, false, tint)


static func _load(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]
