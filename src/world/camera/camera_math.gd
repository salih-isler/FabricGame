class_name CameraMath
extends RefCounted
## Kamera kaydırma ve yakınlaştırma hesapları. Node içermez, birim testiyle doğrulanır.


## Ekrandaki sürükleme miktarını kamera konumu değişimine çevirir.
## Parmak sağa giderse dünya da sağa gitmeli, yani kamera sola kaymalı.
static func pan(camera_position: Vector2, screen_delta: Vector2, zoom: float) -> Vector2:
	return camera_position - screen_delta / zoom


static func clamp_zoom(zoom: float, min_zoom: float, max_zoom: float) -> float:
	return clampf(zoom, min_zoom, max_zoom)


## Yakınlaştırırken imlecin altındaki dünya noktası yerinde kalsın diye yeni kamera konumu.
## screen_offset: imlecin ekran merkezine göre konumu (piksel).
static func zoom_at(
	camera_position: Vector2, screen_offset: Vector2, old_zoom: float, new_zoom: float
) -> Vector2:
	var world_point := camera_position + screen_offset / old_zoom
	return world_point - screen_offset / new_zoom


## Kamera merkezini sınır dikdörtgeninin içinde tutar.
static func clamp_position(camera_position: Vector2, bounds: Rect2) -> Vector2:
	return camera_position.clamp(bounds.position, bounds.end)


## Dikdörtgenin ekrana kenar payıyla sığması için gereken yakınlaştırma.
## margin: 0.1 = her yanda yüzde 5 boşluk.
static func fit_zoom(rect_size: Vector2, viewport_size: Vector2, margin: float) -> float:
	var usable := viewport_size * (1.0 - margin)
	return minf(usable.x / rect_size.x, usable.y / rect_size.y)
