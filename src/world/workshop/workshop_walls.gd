class_name WorkshopWalls
extends Node2D
## Atölyenin zemini ve arka iki duvarı: beton, çalışma alanları, sac duvar, raflar ve
## süslemeler (görev 5.2): oyun saatini gösteren duvar saati, günü gösteren takvim ve babanın
## siyah kurdeleli fotoğrafı.

const WALL_HEIGHT := 150.0
## Kargo bölümü: ön sol kenarda (son satır) bu hücrelerden başlayan yükleme alanı.
const DOCK_START_X := 1
const DOCK_WIDTH := 3
const HAZARD_YELLOW := Color(0.95, 0.78, 0.15)
const HAZARD_BLACK := Color(0.12, 0.12, 0.12)
const SAFETY_LINE := Color(0.95, 0.8, 0.2, 0.85)
const DOCK_SLAB := Color(0.5, 0.51, 0.52)
const LEFT_WALL_COLOR := Color(0.68, 0.69, 0.68)
const RIGHT_WALL_COLOR := Color(0.58, 0.59, 0.58)
const TOP_CAP_COLOR := Color(0.38, 0.4, 0.41)
const WALKWAY_COLOR := Color(0.2, 0.45, 0.33, 0.28)
const PAD_COLOR := Color(0.1, 0.13, 0.16, 0.16)
const LIGHT_POOL := Vector2(620, 310)
## Arka duvarlarla makine alanı arasındaki şerit (hücre): raflar burada durur.
const APRON := 1
## [görsel, duvar boyunca konum]; büyüyen atölyede PROP_REPEAT hücrede bir yinelenir.
const PROP_REPEAT := 11
const RIGHT_PROPS: Array[Array] = [
	["electric_cabinet", -0.3],
	["shelving", 1.3],
	["lumber_rack", 4.2],
	["tool_cabinet", 6.0],
	["barrels", 7.1],
	["shelving", 9.0]
]
const LEFT_PROPS: Array[Array] = [["lumber_rack", 1.3], ["tool_cabinet", 3.2], ["shelving", 5.0]]

const CLOCK_RADIUS := 15.0
const CLOCK_FACE := Color(0.96, 0.93, 0.84)
const CLOCK_RIM := Color(0.3, 0.22, 0.15)
const HAND_COLOR := Color(0.12, 0.1, 0.08)
const CALENDAR_PAPER := Color(0.97, 0.96, 0.92)
const CALENDAR_HEADER := Color(0.75, 0.2, 0.18)
const PHOTO_FRAME := Color(0.42, 0.29, 0.16)
const PHOTO_SEPIA := Color(0.78, 0.68, 0.52)
const PHOTO_FIGURE := Color(0.46, 0.37, 0.27)
const RIBBON := Color(0.08, 0.08, 0.08)

var _grid: IsoGrid
var _station_cells: Array[Vector2i] = []
var _light: GradientTexture2D
var _minute_of_day := 8 * 60
var _day := 1
var _cells := Vector2i.ONE
var _top := Vector2.ZERO
var _left_end := Vector2.ZERO
var _right_end := Vector2.ZERO


func setup(grid: IsoGrid) -> void:
	_grid = grid
	queue_redraw()


func bind_time(time: TimeSystem) -> void:
	_minute_of_day = time.minute_of_day
	_day = time.day
	time.minute_passed.connect(_on_minute_passed)
	time.day_started.connect(_on_day_started)
	queue_redraw()


func _on_minute_passed(minute_of_day: int) -> void:
	_minute_of_day = minute_of_day
	# Yelkovan dakikada bir oynar ama saniyede onlarca kez yeniden çizmeye gerek yok.
	if minute_of_day % 5 == 0:
		queue_redraw()


func _on_day_started(day: int) -> void:
	_day = day
	queue_redraw()


func _draw() -> void:
	if _grid == null:
		return
	_cells = _grid.size
	var back := -0.5 - APRON
	_top = _iso(back, back)
	_right_end = _iso(_cells.x - 0.5, back)
	_left_end = _iso(back, _cells.y - 0.5)
	var floor_area := Rect2(-APRON, -APRON, _cells.x + APRON, _cells.y + APRON)
	IsoDraw.ground(self, _grid, floor_area, "concrete")
	_draw_floor_marks()
	_draw_light_pools()
	for i in _cells.x + APRON:
		SpriteBank.draw(self, "wall_right_" + _wall_kind(i), _iso(i - APRON, back))
	for i in _cells.y + APRON:
		SpriteBank.draw(self, "wall_left_" + _wall_kind(i), _iso(back, i - APRON))
	_on_wall(false, 3.5 / (_cells.y + APRON), 0.62, _draw_photo)
	_on_wall(true, 3.5 / (_cells.x + APRON), 0.66, _draw_clock)
	_on_wall(true, 5.5 / (_cells.x + APRON), 0.62, _draw_calendar)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_back_props()


## Tezgahların bulunduğu hücreler; altlarına işaretli çalışma alanı boyanır.
func set_station_cells(cells: Array[Vector2i]) -> void:
	_station_cells = cells.duplicate()
	queue_redraw()


## Fabrikanın dış köşeleri (arka duvarlar dahil), kamera sınırı için.
func back_corners() -> Array[Vector2]:
	var back := -0.5 - APRON
	return [_iso(back, back), _iso(_grid.size.x - 0.5, back), _iso(back, _grid.size.y - 0.5)]


static func _wall_kind(index: int) -> String:
	match index % 4:
		0:
			return "column"
		2:
			return "window"
	return "plain"


## Arka duvarların dibindeki şerit: raflar, dolaplar ve forklift. Bu şeride makine konmaz.
func _draw_back_props() -> void:
	for x in range(0, _cells.x, PROP_REPEAT):
		for item in RIGHT_PROPS:
			if x + item[1] < _cells.x - 0.6:
				SpriteBank.draw(self, "prop_" + item[0], _iso(x + item[1], -1.05))
	for y in range(0, _cells.y - 3, PROP_REPEAT):
		for item in LEFT_PROPS:
			if y + item[1] < _cells.y - 2.5:
				SpriteBank.draw(self, "prop_" + item[0] + "_side", _iso(-1.05, y + item[1]))
	SpriteBank.draw(self, "prop_forklift", _iso(-0.9, _cells.y - 1.4))


## Tavan lambalarının zemindeki yumuşak ışığı.
func _draw_light_pools() -> void:
	if _light == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 0.97, 0.88, 0.2))
		gradient.set_color(1, Color(1.0, 0.97, 0.88, 0.0))
		_light = GradientTexture2D.new()
		_light.gradient = gradient
		_light.fill = GradientTexture2D.FILL_RADIAL
		_light.fill_from = Vector2(0.5, 0.5)
		_light.fill_to = Vector2(1.0, 0.5)
	for x in range(1, _cells.x, 4):
		for y in range(1, _cells.y, 4):
			draw_texture_rect(_light, Rect2(_iso(x, y) - LIGHT_POOL / 2.0, LIGHT_POOL), false)


## Duvar düzlemine çizer: yerel x duvar boyunca, yerel y dikey (yukarı negatif).
func _on_wall(right_wall: bool, t: float, height_ratio: float, painter: Callable) -> void:
	var end := _right_end if right_wall else _left_end
	var origin := _top.lerp(end, t) + Vector2(0, -WALL_HEIGHT * height_ratio)
	var along := (end - _top).normalized()
	draw_set_transform_matrix(Transform2D(along, Vector2.DOWN, origin))
	painter.call()


func _draw_clock() -> void:
	draw_circle(Vector2.ZERO, CLOCK_RADIUS + 2.5, CLOCK_RIM)
	draw_circle(Vector2.ZERO, CLOCK_RADIUS, CLOCK_FACE)
	for i in 12:
		var angle := TAU * i / 12.0
		var direction := Vector2(sin(angle), -cos(angle))
		var inner := 0.78 if i % 3 == 0 else 0.86
		draw_line(direction * CLOCK_RADIUS * inner, direction * CLOCK_RADIUS * 0.95, CLOCK_RIM, 1.0)
	var hours := (_minute_of_day / 60.0) / 12.0
	var minutes := (_minute_of_day % 60) / 60.0
	var hour_hand := Vector2(sin(TAU * hours), -cos(TAU * hours)) * CLOCK_RADIUS * 0.5
	var minute_hand := Vector2(sin(TAU * minutes), -cos(TAU * minutes)) * CLOCK_RADIUS * 0.8
	draw_line(Vector2.ZERO, hour_hand, HAND_COLOR, 2.0)
	draw_line(Vector2.ZERO, minute_hand, HAND_COLOR, 1.2)
	draw_circle(Vector2.ZERO, 1.6, HAND_COLOR)


func _draw_calendar() -> void:
	var page := Rect2(-13, -16, 26, 30)
	draw_rect(page, CALENDAR_PAPER)
	draw_rect(Rect2(page.position, Vector2(page.size.x, 8)), CALENDAR_HEADER)
	draw_rect(page, CLOCK_RIM, false, 1.0)
	var font := ThemeDB.fallback_font
	var text := str(_day)
	var font_size := 14
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(
		font, Vector2(-width / 2.0, 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, HAND_COLOR
	)


func _draw_photo() -> void:
	var frame := Rect2(-15, -19, 30, 36)
	draw_rect(frame, PHOTO_FRAME)
	draw_rect(frame.grow(-3.5), PHOTO_SEPIA)
	# Babanın silueti: baş ve omuzlar.
	draw_circle(Vector2(0, -5), 5.0, PHOTO_FIGURE)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-10, 13.5), Vector2(-7, 3), Vector2(7, 3), Vector2(10, 13.5)]),
		PHOTO_FIGURE
	)
	# Köşede siyah kurdele.
	draw_colored_polygon(
		PackedVector2Array([Vector2(7, -19), Vector2(15, -19), Vector2(15, -11)]), RIBBON
	)


## Kesirli hücre koordinatının dünya noktası (hücre merkezi tam sayıdadır).
func _iso(fx: float, fy: float) -> Vector2:
	var half := Vector2(_grid.tile_size) / 2.0
	return Vector2((fx - fy) * half.x + half.x, (fx + fy) * half.y + half.y)


## Zemin işaretleri: tezgah alanı ile yürüme yolunu ayıran sarı çizgi ve kargo bölümü.
func _draw_floor_marks() -> void:
	var size := _grid.size
	var walkway_y := size.y - 3.5
	var lane := [
		_iso(-0.5 - APRON, walkway_y),
		_iso(size.x - 0.5, walkway_y),
		_iso(size.x - 0.5, walkway_y + 1.6),
		_iso(-0.5 - APRON, walkway_y + 1.6)
	]
	draw_colored_polygon(PackedVector2Array(lane), WALKWAY_COLOR)
	draw_line(lane[0], lane[1], SAFETY_LINE, 3.0)
	draw_line(lane[3], lane[2], SAFETY_LINE, 3.0)
	for cell in _station_cells:
		_draw_station_pad(cell)
	var x0 := DOCK_START_X - 0.5
	var x1 := DOCK_START_X + DOCK_WIDTH - 0.5
	var edge := size.y - 0.5
	# Dışarıdaki yükleme rampası.
	draw_colored_polygon(
		PackedVector2Array(
			[_iso(x0, edge), _iso(x1, edge), _iso(x1, edge + 0.6), _iso(x0, edge + 0.6)]
		),
		DOCK_SLAB
	)
	draw_line(_iso(x0, edge + 0.6), _iso(x1, edge + 0.6), DOCK_SLAB.darkened(0.35), 3.0)
	# İçeride sarı-siyah tehlike şeridi ve yükleme alanı çerçevesi.
	var stripes := DOCK_WIDTH * 4
	for i in stripes:
		var a := lerpf(x0, x1, i / float(stripes))
		var b := lerpf(x0, x1, (i + 1) / float(stripes))
		draw_colored_polygon(
			PackedVector2Array(
				[_iso(a, edge - 0.25), _iso(b, edge - 0.25), _iso(b, edge), _iso(a, edge)]
			),
			HAZARD_YELLOW if i % 2 == 0 else HAZARD_BLACK
		)
	var frame := PackedVector2Array(
		[
			_iso(x0, edge - 1.0),
			_iso(x1, edge - 1.0),
			_iso(x1, edge),
			_iso(x0, edge),
			_iso(x0, edge - 1.0)
		]
	)
	draw_polyline(frame, SAFETY_LINE, 2.0)


## Makinenin altındaki koyu alan ve köşelerindeki sarı işaretler.
func _draw_station_pad(cell: Vector2i) -> void:
	var c := Vector2(cell)
	var pad := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := c + corner * 0.55
		pad.append(_iso(at.x, at.y))
		draw_line(_iso(at.x, at.y), _iso(at.x - corner.x * 0.25, at.y), SAFETY_LINE, 2.5)
		draw_line(_iso(at.x, at.y), _iso(at.x, at.y - corner.y * 0.25), SAFETY_LINE, 2.5)
	draw_colored_polygon(pad, PAD_COLOR)


## Kamyonun yanaşacağı nokta (rampanın dış kenarı, kargo bölümünün ortası).
func dock_point() -> Vector2:
	return _iso(DOCK_START_X + (DOCK_WIDTH - 1) / 2.0, _grid.size.y + 0.1)


## Kamyonun geldiği/gittiği nokta: ana yolun ortası.
func road_point() -> Vector2:
	return _iso(DOCK_START_X + (DOCK_WIDTH - 1) / 2.0, _grid.size.y + 2.6)
