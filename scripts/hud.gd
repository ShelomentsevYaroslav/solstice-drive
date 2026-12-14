extends Control

const Car = preload("res://scripts/car_controller.gd")
const Timing = preload("res://scripts/lap_timer.gd")
const Track = preload("res://scripts/layout.gd")
const BOLD = preload("res://art/BarlowCondensed-BoldItalic.res")
const TEXT = preload("res://art/BarlowCondensed-SemiBold.res")
const LIGHT: Color = Color("f6fafb")
const TURQUOISE: Color = Color("53ffe3")
const ORANGE: Color = Color("ff572e")
const DARK: Color = Color("111923")
const SMOKE: Color = Color(0.05, 0.08, 0.13, 0.78)
const DIM: Color = Color(0.94, 0.98, 1.0, 0.43)
const START: float = PI * 0.8
const SWEEP: float = PI * 1.4
const MAP_SCALE: float = 0.44

@export var car: Car
@export var timing: Timing
var _map_line: PackedVector2Array = PackedVector2Array()
var _hint: float = 1.0
var _revs: float = 0.0


func _ready() -> void:
	for i: int in range(129):
		_map_line.append((Track.route(Track.LENGTH * i / 128.0) - Vector2(92, 0)) * MAP_SCALE)


func _process(delta: float) -> void:
	if car == null or timing == null:
		return
	_hint = move_toward(_hint, 1.0 if car.speed_kph < 2.0 else 0.0, delta * 1.6)
	_revs = lerpf(_revs, car.rpm, 1.0 - exp(-19.0 * delta))
	queue_redraw()


func _draw() -> void:
	if car == null or timing == null:
		return
	_brand(Vector2(50, 44))
	_clock(Vector2(size.x - 51, 42))
	_map(Vector2(147, size.y - 169))
	_dial(Vector2(size.x - 197, size.y - 173))
	_score(Vector2(51, 131))
	if _hint > 0.01:
		_controls(Vector2(size.x * 0.5, size.y - 53))


func _label(
	pos: Vector2,
	value: String,
	px: int,
	color: Color,
	font: Font = TEXT,
	align: float = 0.0,
	shadow: bool = true
) -> void:
	var w: float = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var point: Vector2 = (pos - Vector2(w * align, 0)).round()
	if shadow:
		draw_string_outline(
			font,
			point + Vector2(0, 2),
			value,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			px,
			3,
			Color(0.025, 0.042, 0.08, 0.38 * color.a)
		)
	draw_string(font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _slab(p: Vector2, w: float, h: float, color: Color, lean: float = 9.0) -> void:
	draw_colored_polygon(
		PackedVector2Array(
			[p + Vector2(lean, 0), p + Vector2(w + lean, 0), p + Vector2(w, h), p + Vector2(0, h)]
		),
		color
	)


func _brand(p: Vector2) -> void:
	_slab(p, 244, 64, SMOKE, 13)
	_slab(p, 6, 64, ORANGE, 13)
	var sun: Vector2 = p + Vector2(46, 31)
	var arc: PackedVector2Array = PackedVector2Array()
	for i: int in range(21):
		arc.append(sun + Vector2.from_angle(PI + PI * i / 20.0) * 21.0)
	draw_colored_polygon(arc, ORANGE)
	for i: int in range(3):
		_slab(sun + Vector2(-24 + 4 * i, 3 + 6 * i), 46 - i * 9, 4, Color("ffb446"), 2.5)
	_label(p + Vector2(81, 35), "SOLSTICE", 39, LIGHT, BOLD, 0.0, false)
	_label(p + Vector2(81, 54), "C O A S T A L   C I R C U I T", 15, TURQUOISE, TEXT, 0.0, false)


func _stamp(seconds: float) -> String:
	var ms: int = int(seconds * 1000.0)
	return "%02d:%02d.%03d" % [ms / 60000, (ms / 1000) % 60, ms % 1000]


func _clock(p: Vector2) -> void:
	_slab(p + Vector2(-258, 0), 240, 49, SMOKE, 10)
	_slab(p + Vector2(-258, 0), 79, 49, ORANGE, 10)
	_label(p + Vector2(-214, 34), "LAP %02d" % timing.lap, 25, LIGHT, BOLD, 0.5, false)
	_label(p + Vector2(-92, 36), _stamp(timing.time), 34, LIGHT, BOLD, 0.5, false)
	if timing.best > 0.0:
		_label(p + Vector2(-20, 80), "BEST   " + _stamp(timing.best), 24, TURQUOISE, BOLD, 1.0)


func _score(p: Vector2) -> void:
	var active: bool = car.drift_points > 0.0
	var color: Color = TURQUOISE if active else LIGHT
	_slab(p, 160, 40, SMOKE, 8)
	for i: int in range(3):
		_slab(p + Vector2(15 + i * 7, 11), 4, 18, ORANGE if active else TURQUOISE, 5)
	_label(p + Vector2(45, 28), "DRIFT", 22, color, TEXT, 0.0, false)
	_label(p + Vector2(149, 29), str(int(car.drift_points)), 27, color, BOLD, 1.0, false)
	if active:
		_label(Vector2(size.x * 0.5, 118), "+%d" % int(car.drift_points), 62, TURQUOISE, BOLD, 0.5)
		_label(Vector2(size.x * 0.5, 149), "D R I F T", 22, LIGHT, BOLD, 0.5)


func _map(center: Vector2) -> void:
	draw_set_transform(center)
	draw_circle(Vector2.ZERO, 123.0, Color(0.025, 0.064, 0.103, 0.61), true, -1.0, true)
	draw_arc(Vector2.ZERO, 123.0, 0, TAU, 104, Color(1, 1, 1, 0.35), 1.5, true)
	draw_polyline(_map_line, Color(0.04, 0.10, 0.14, 0.92), 12.0, true)
	draw_polyline(_map_line, LIGHT, 6.0, true)
	var pad: Vector2 = (Track.PAD - Vector2(92, 0)) * MAP_SCALE
	draw_circle(pad, 21.0, Color(0.08, 0.93, 0.79, 0.2))
	draw_arc(pad, 21.0, 0, TAU, 48, TURQUOISE, 1.6, true)
	_label(pad + Vector2(0, 6), "D", 19, TURQUOISE, BOLD, 0.5, false)
	for ramp: Vector2 in [Track.RAMP_A, Track.RAMP_B]:
		var j: Vector2 = (ramp - Vector2(92, 0)) * MAP_SCALE
		var d: float = 1.0 if ramp == Track.RAMP_A else -1.0
		for i: int in range(2):
			draw_polyline(
				PackedVector2Array(
					[j + Vector2(-5, d * 3), j + Vector2(0, -d * 1), j + Vector2(5, d * 3)]
				),
				Color("ffbf43"),
				2.5,
				true
			)
			j.y += 6.0 * d
	var goal: Vector2 = (timing.checkpoint() - Vector2(92, 0)) * MAP_SCALE
	draw_circle(goal, 6.0, TURQUOISE, true, -1, true)
	draw_circle(goal, 3.0, DARK, true, -1, true)
	_label(Vector2(87, -65), "N", 20, LIGHT, BOLD, 0.5)
	var location: Vector2 = Vector2(car.global_position.x - 92, car.global_position.z) * MAP_SCALE
	draw_set_transform(center + location.limit_length(113), -car.rotation.y)
	var arrow: PackedVector2Array = PackedVector2Array(
		[Vector2(0, -14), Vector2(10, 11), Vector2(0, 6), Vector2(-10, 11)]
	)
	draw_colored_polygon(arrow, ORANGE)
	arrow.append(arrow[0])
	draw_polyline(arrow, LIGHT, 2.0, true)
	draw_set_transform(Vector2.ZERO)


func _dial(center: Vector2) -> void:
	draw_set_transform(center)
	draw_circle(Vector2.ZERO, 134.0, Color(0.025, 0.045, 0.082, 0.62), true, -1.0, true)
	var speed: float = minf(1.0, car.speed_kph / 300.0)
	draw_arc(
		Vector2.ZERO, 146.0, START, START + SWEEP, 112, Color(0.06, 0.10, 0.16, 0.55), 6.0, true
	)
	if speed > 0.001:
		draw_arc(Vector2.ZERO, 146.0, START, START + SWEEP * speed, 96, LIGHT, 5.0, true)
	var redline: float = START + SWEEP * 0.875
	draw_arc(Vector2.ZERO, 133.0, START, redline, 96, DIM, 6.0, true)
	draw_arc(Vector2.ZERO, 133.0, redline, START + SWEEP, 32, ORANGE, 6.0, true)
	var needle: float = START + SWEEP * minf(1.0, _revs / 8000.0)
	draw_arc(
		Vector2.ZERO, 133.0, START, needle, 72, TURQUOISE if _revs < 7000.0 else ORANGE, 8.0, true
	)
	for i: int in range(41):
		var dir: Vector2 = Vector2.from_angle(START + SWEEP * i / 40.0)
		var primary: bool = i % 5 == 0
		var ink: Color = LIGHT if i < 35 else ORANGE
		draw_line(
			dir * 122,
			dir * (111 if primary else 117),
			ink if primary else DIM,
			3.0 if primary else 1.4,
			true
		)
		if primary:
			_label(dir * 98 + Vector2(0, 6), str(i / 5), 18, ink, TEXT, 0.5, false)
	var marker: Vector2 = Vector2.from_angle(needle)
	draw_line(marker * 103, marker * 140, LIGHT, 4.0, true)
	var digits: String = "%03d" % mini(999, roundi(car.speed_kph))
	for i: int in range(3):
		var faint: bool = (i == 0 and car.speed_kph < 99.5) or (i == 1 and car.speed_kph < 9.5)
		_label(Vector2(-51 + i * 49, 35), digits[i], 107, DIM if faint else LIGHT, BOLD, 0.5, false)
	_label(Vector2(-2, 63), "K M / H", 20, LIGHT, TEXT, 0.5, false)
	_slab(Vector2(-31, 78), 53, 45, ORANGE, 9)
	var gear: String = str(car.gear)
	if car.gear <= 0:
		gear = "R" if car.gear < 0 else "N"
	_label(Vector2(0, 113), gear, 39, LIGHT, BOLD, 0.5, false)
	_label(Vector2(-41, 105), "AUTO", 15, LIGHT, TEXT, 1.0, false)
	_label(Vector2(40, 105), "RPM ×1K", 14, LIGHT, TEXT, 0.0, false)
	draw_set_transform(Vector2.ZERO)


func _controls(p: Vector2) -> void:
	var tint: Color = LIGHT
	tint.a = _hint
	var dark: Color = SMOKE
	dark.a *= _hint
	_slab(p + Vector2(-202, -24), 396, 42, dark)
	_label(p + Vector2(-173, 4), "C", 22, tint, BOLD, 0.5, false)
	_label(p + Vector2(-151, 4), "CAMERA", 18, tint, TEXT, 0.0, false)
	_label(p + Vector2(-55, 4), "R", 22, tint, BOLD, 0.5, false)
	_label(p + Vector2(-36, 4), "RESET", 18, tint, TEXT, 0.0, false)
	_label(p + Vector2(54, 4), "SPACE", 21, tint, BOLD, 0.5, false)
	_label(p + Vector2(91, 4), "HANDBRAKE", 18, tint, TEXT, 0.0, false)
