class_name IsoGrid
extends RefCounted
## İzometrik ızgara ile dünya koordinatı arasındaki dönüşümler.
## TileMapLayer'ın TILE_SHAPE_ISOMETRIC + TILE_LAYOUT_DIAMOND_DOWN düzeniyle aynı sonucu verir;
## böylece mantık katmanı sahneye ihtiyaç duymadan hücre hesabı yapabilir.

var tile_size: Vector2i
var size: Vector2i


func _init(p_tile_size: Vector2i, p_size: Vector2i) -> void:
	assert(p_tile_size.x > 0 and p_tile_size.y > 0, "Karo boyutu pozitif olmalı")
	assert(p_size.x > 0 and p_size.y > 0, "Izgara boyutu pozitif olmalı")
	tile_size = p_tile_size
	size = p_size


## Hücrenin merkezinin dünya koordinatı.
func cell_to_world(cell: Vector2i) -> Vector2:
	var half := _half_tile()
	return Vector2((cell.x - cell.y) * half.x + half.x, (cell.x + cell.y) * half.y + half.y)


## Dünya noktasının içinde bulunduğu hücre. Izgara dışındaki noktalar için de hücre döndürür;
## sınır kontrolü için has_cell() kullanılır.
func world_to_cell(point: Vector2) -> Vector2i:
	var half := _half_tile()
	var u := (point.x - half.x) / half.x
	var v := (point.y - half.y) / half.y
	return Vector2i(floori((u + v) / 2.0 + 0.5), floori((v - u) / 2.0 + 0.5))


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


## Bütün ızgarayı kapsayan dünya dikdörtgeni (elmasın dış köşeleri dahil).
func world_rect() -> Rect2:
	var half := _half_tile()
	var cells_sum := size.x + size.y
	return Rect2(
		Vector2(-(size.y - 1) * half.x, 0.0), Vector2(cells_sum * half.x, cells_sum * half.y)
	)


func cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			result.append(Vector2i(x, y))
	return result


func _half_tile() -> Vector2:
	return Vector2(tile_size) / 2.0
