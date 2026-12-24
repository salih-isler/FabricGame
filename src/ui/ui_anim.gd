class_name UiAnim
extends RefCounted
## Arayüz geçişleri: pencereler solarak ve hafif büyüyerek açılır, solarak kapanır; düğmeler
## basınca esner; sayılar hedefe sayarak gider. Bütün süreler gerçek saniyedir ve oyun
## hızından bağımsızdır.

const OPEN_SECONDS := 0.22
const CLOSE_SECONDS := 0.16
const OPEN_FROM_SCALE := 0.94
const TWEEN_META := &"ui_anim_tween"
const CLOSING_META := &"ui_anim_closing"


## Pencereyi açar: görünür olur, saydamdan opaklığa ve hafif küçükten tam boya geçer.
## Pencerenin "Center" adlı çocuğu varsa ölçek ona uygulanır (karartma ölçeklenmez).
static func open(dialog: Control) -> void:
	_kill(dialog)
	if dialog.has_meta(CLOSING_META):
		dialog.remove_meta(CLOSING_META)
	var was_visible := dialog.visible and dialog.modulate.a > 0.99
	dialog.show()
	if was_visible:
		return
	dialog.modulate.a = 0.0
	var content := dialog.get_node_or_null("Center") as Control
	var tween := dialog.create_tween().set_parallel()
	tween.tween_property(dialog, "modulate:a", 1.0, OPEN_SECONDS)
	if content != null:
		content.pivot_offset = dialog.get_viewport_rect().size / 2.0
		content.scale = Vector2.ONE * OPEN_FROM_SCALE
		(
			tween
			. tween_property(content, "scale", Vector2.ONE, OPEN_SECONDS + 0.08)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
	dialog.set_meta(TWEEN_META, tween)


## Pencereyi solarak kapatır; kapanış süresince is_shown() false döner.
static func close(dialog: Control) -> void:
	if not dialog.visible or dialog.has_meta(CLOSING_META):
		return
	_kill(dialog)
	dialog.set_meta(CLOSING_META, true)
	var tween := dialog.create_tween()
	tween.tween_property(dialog, "modulate:a", 0.0, CLOSE_SECONDS)
	tween.tween_callback(
		func() -> void:
			dialog.hide()
			dialog.modulate.a = 1.0
			if dialog.has_meta(CLOSING_META):
				dialog.remove_meta(CLOSING_META)
	)
	dialog.set_meta(TWEEN_META, tween)


## Açık mı (kapanmakta olan pencere açık sayılmaz)?
static func is_shown(dialog: Control) -> bool:
	return dialog.visible and not dialog.has_meta(CLOSING_META)


## Düğmeye basınca kısa bir esneme.
static func bounce(control: Control) -> void:
	control.pivot_offset = control.size / 2.0
	var tween := control.create_tween()
	tween.tween_property(control, "scale", Vector2.ONE * 0.92, 0.06)
	tween.tween_property(control, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)


## Bir sayıyı eskisinden yenisine sayarak gösterir. setter her ara değerle çağrılır.
static func count(owner: Node, from: int, to: int, seconds: float, setter: Callable) -> Tween:
	var tween := owner.create_tween()
	var step := func(value: float) -> void: setter.call(roundi(value))
	tween.tween_method(step, float(from), float(to), seconds).set_ease(Tween.EASE_OUT)
	return tween


static func _kill(dialog: Control) -> void:
	if dialog.has_meta(TWEEN_META):
		var tween: Tween = dialog.get_meta(TWEEN_META)
		if tween != null and tween.is_valid():
			tween.kill()
		dialog.remove_meta(TWEEN_META)
