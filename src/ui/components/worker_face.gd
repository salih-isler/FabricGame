class_name WorkerFace
extends Control
## Çalışanın yüzü: atölyedeki karakterin baş kısmı, kişinin kendi renkleriyle.

const HEAD_REGION := Rect2(21, 17, 54, 54)
const TINT := preload("res://src/entities/worker/worker_tint.gdshader")


func _init() -> void:
	custom_minimum_size = Vector2(52, 52)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_worker(definition: WorkerDef) -> void:
	var tint := ShaderMaterial.new()
	tint.shader = TINT
	tint.set_shader_parameter("mask", Worker.SHEET_MASK)
	tint.set_shader_parameter("shirt", definition.shirt_color)
	tint.set_shader_parameter("hair", definition.hair_color)
	tint.set_shader_parameter("skin", definition.skin_color)
	material = tint
	queue_redraw()


func _draw() -> void:
	var side := minf(size.x, size.y)
	var target := Rect2((size - Vector2(side, side)) / 2.0, Vector2(side, side))
	draw_texture_rect_region(Worker.SHEET, target, HEAD_REGION)
