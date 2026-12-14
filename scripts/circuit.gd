@tool
extends StaticBody3D

const Geo = preload("res://scripts/geometry.gd")
const Track = preload("res://scripts/layout.gd")
const Scenery = preload("res://scripts/coast.gd")
const ROAD_SHADER = preload("res://art/tarmac.gdshader")
const DISPLAY = preload("res://art/BarlowCondensed-BoldItalic.res")
const TEXT = preload("res://art/BarlowCondensed-SemiBold.res")
const WHITE: Color = Color("fff6df")
const RED: Color = Color("ff4325")
const GOLD: Color = Color("ffb421")
const BLACK: Color = Color("161928")
const MINT: Color = Color("38e8c9")
const METAL: Color = Color("67707a")

var _road: Geo = Geo.new()
var _paint: Geo = Geo.new()
var _solid: Geo = Geo.new()
var _signs: Geo = Geo.new()


func _ready() -> void:
	_loop()
	_drift_pad()
	_ramp(Track.RAMP_A, 1.0, 2.4, 16.0)
	_ramp(Track.RAMP_B, -1.0, 4.0, 21.0)
	_gate()
	_decorate()
	var shader_mat: ShaderMaterial = ShaderMaterial.new()
	shader_mat.shader = ROAD_SHADER
	var deck: MeshInstance3D = _road.build(self, "Asphalt")
	deck.mesh.surface_set_material(0, shader_mat)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lines: MeshInstance3D = _paint.build(self, "Paint")
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_solid.build(self, "Barriers")
	_signs.build(self, "Signage", 0.7, 0.0, 0.22)
	Scenery.new().build(self)


func _collision(center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.transform = Transform3D(basis, center)
	add_child(collider, false, Node.INTERNAL_MODE_BACK)


func _stripe(
	start: float, end: float, x: float, width: float, col: Color, h: float = 0.026
) -> void:
	var a: float = x - width * 0.5
	var b: float = x + width * 0.5
	_paint.quad(
		Track.point(start, a, h),
		Track.point(end, a, h),
		Track.point(end, b, h),
		Track.point(start, b, h),
		col
	)


func _loop() -> void:
	var step: float = Track.LENGTH / 400.0
	for i: int in range(400):
		var s: float = i * step
		var e: float = s + step
		_road.quad(
			Track.point(s, -9.6, 0.015),
			Track.point(e, -9.6, 0.015),
			Track.point(e, 9.6, 0.015),
			Track.point(s, 9.6, 0.015),
			WHITE
		)
		var access: bool = (s > 62.0 and s < 184.0) or (s > 604.0 and s < 744.0)
		for side: float in [-1.0, 1.0]:
			_stripe(s, e, side * 8.46, 0.18, WHITE)
			_stripe(s, e, side * 8.09, 0.066, WHITE)
			if i % 3 == 0:
				_stripe(s, e, side * 3.08, 0.136, WHITE)
			if access:
				_stripe(s, e, side * 9.06, 0.77, MINT if i % 2 == 0 else BLACK)
			else:
				var a: Vector3 = Track.point(s, side * 9.11, 0.04)
				var b: Vector3 = Track.point(e, side * 9.11, 0.04)
				var basis: Basis = Basis.looking_at(b - a, Vector3.UP)
				var size: Vector3 = Vector3(0.84, 0.095, a.distance_to(b) + 0.02)
				_solid.box((a + b) * 0.5, size, WHITE if i % 2 == 0 else RED, basis)
				_collision((a + b) * 0.5, size, basis)
		if (s > 230.0 and s < 535.0) or (s > 767.0 and s < 1063.0):
			var a: Vector3 = Track.point(s, -12.1, 0.49)
			var b: Vector3 = Track.point(e, -12.1, 0.49)
			var basis: Basis = Basis.looking_at(b - a, Vector3.UP)
			var size: Vector3 = Vector3(0.52, 1.0, a.distance_to(b) + 0.06)
			_solid.box((a + b) * 0.5, size, WHITE if i % 4 < 2 else BLACK, basis)
			_collision((a + b) * 0.5, size, basis)
			if i % 5 == 0:
				_chevron((a + b) * 0.5 + basis.y * 1.6, basis.rotated(Vector3.UP, 1.12))
	# Timing stripe and staggered grid boxes.
	for j: int in range(3):
		for k: int in range(36):
			_stripe(
				37.25 + j * 0.5,
				37.75 + j * 0.5,
				k * 0.5 - 8.75,
				0.5,
				WHITE if (j + k) % 2 == 0 else BLACK,
				0.042
			)
	for i: int in range(12):
		var s: float = 32.0 - 4.9 * i
		var x: float = -4.7 if i % 2 == 0 else 4.7
		_stripe(s, s + 0.14, x, 3.64, WHITE)
		for edge: float in [-1.0, 1.0]:
			_stripe(s - 1.42, s, x + edge * 1.75, 0.14, WHITE)


func _chevron(p: Vector3, axes: Basis) -> void:
	_solid.box(p, Vector3(3.2, 1.56, 0.16), BLACK, axes)
	for off: float in [-0.85, 0.45]:
		for t: float in [-1.0, 1.0]:
			_signs.box(
				p + axes * Vector3(off, t * 0.298, 0.091),
				Vector3(0.88, 0.285, 0.022),
				GOLD,
				axes * Basis(Vector3.BACK, -t * 0.79)
			)


func _drift_pad() -> void:
	var middle: Vector3 = Vector3(Track.PAD.x, 0.009, Track.PAD.y)
	for i: int in range(128):
		var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 128.0)
		var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 128.0)
		_road.tri(middle, middle + b * Track.PAD_RADIUS, middle + a * Track.PAD_RADIUS, WHITE)
		var p: Vector3 = middle + Vector3.UP * 0.021
		for r: float in [14.0, 27.0, 40.0, 50.0]:
			if i % 2 == 0 and r < 50.0:
				continue
			_paint.quad(
				p + b * r,
				p + a * r,
				p + a * (r + 0.27),
				p + b * (r + 0.27),
				MINT if r == 50.0 else WHITE
			)
		for r: float in [20.0, 21.5, 32.0, 33.5]:
			var u: float = r + 1.6 * sin(i * TAU / 64.0)
			var v: float = r + 1.6 * sin((i + 1) * TAU / 64.0)
			_paint.quad(
				p + a * u, p + b * v, p + b * (v + 0.23), p + a * (u + 0.23), Color("393f4a")
			)
		if i % 16 == 0:
			_cone(middle + a * 13.0)
	for x: float in [-1.0, 1.0]:
		var sign_pos: Vector3 = middle + Vector3(x * 17.0, 2.15, -47.0)
		_billboard(sign_pos, "DRIFT   /   01", MINT)


func _cone(p: Vector3) -> void:
	_solid.box(p, Vector3(0.52, 0.10, 0.52), BLACK)
	_solid.tube(p, p + Vector3.UP * 0.82, 0.24, 0.04, RED)
	_solid.tube(p + Vector3.UP * 0.36, p + Vector3.UP * 0.52, 0.161, 0.122, WHITE)


func _ramp(pos: Vector2, dir: float, rise: float, length: float) -> void:
	var f: Vector3 = Vector3.FORWARD * dir
	var p: Vector3 = Vector3(pos.x, 0.0, pos.y)
	var start: Vector3 = p - f * length * 0.5
	var end: Vector3 = p + f * length * 0.5 + Vector3.UP * rise
	var axes: Basis = Basis.looking_at(end - start, Vector3.UP)
	var up: Vector3 = axes.y
	var center: Vector3 = (end + start) * 0.5 - up * 0.15
	var dims: Vector3 = Vector3(10, 0.30, start.distance_to(end))
	_solid.box(center, dims, Color("3b4352"), axes)
	_collision(center, dims, axes)
	for side: float in [-1.0, 1.0]:
		_solid.box(
			center + axes.x * side * 4.68 + up * 0.158, Vector3(0.48, 0.025, dims.z), GOLD, axes
		)
		_solid.tri(
			start + axes.x * side * 4.98,
			end + axes.x * side * 4.98,
			end + axes.x * side * 4.98 - Vector3.UP * rise,
			BLACK
		)
		for i: int in range(4):
			var offset: Vector3 = (
				start.lerp(end, 0.14 + 0.222 * i) + axes.x * side * 1.65 + up * 0.03
			)
			_signs.box(
				offset, Vector3(3.95, 0.04, 0.75), GOLD, axes * Basis(Vector3.UP, -side * 0.53)
			)
		for i: int in range(6):
			_cone(start - f * i * 3.7 + axes.x * side * 5.7)
	_solid.box(end - Vector3.UP * rise * 0.5, Vector3(10, rise, 0.18), BLACK)
	_collision(end - Vector3.UP * rise * 0.5, Vector3(10, rise, 0.18))
	_road.box(p - f * 16, Vector3(12.6, 0.018, 93), WHITE)


func _letter(
	p: Vector3, content: String, scale_px: float, color: Color, italic: bool = true
) -> void:
	var label: Label3D = Label3D.new()
	label.text = content
	label.font = DISPLAY if italic else TEXT
	label.font_size = 128
	label.outline_size = 0
	label.modulate = color
	label.pixel_size = scale_px
	label.position = p
	label.double_sided = false
	add_child(label, false, Node.INTERNAL_MODE_BACK)


func _billboard(p: Vector3, content: String, color: Color) -> void:
	_solid.box(p, Vector3(9.0, 2.35, 0.32), BLACK)
	_solid.box(p + Vector3.DOWN * 1.25, Vector3(9.0, 0.19, 0.28), color)
	for s: float in [-1.0, 1.0]:
		_solid.box(p + Vector3(s * 3, -1.4, 0), Vector3(0.2, 1.55, 0.19), METAL)
	_letter(p + Vector3.BACK * 0.18, content, 0.016, color)
	_collision(p - Vector3.UP * 0.45, Vector3(9, 3.4, 0.32))


func _gate() -> void:
	var p: Vector3 = Track.point(Track.FINISH, 0, 6.45)
	for s: float in [-1.0, 1.0]:
		var foot: Vector3 = p + Vector3(s * 10.8, -3.16, 0)
		_solid.box(foot, Vector3(1.34, 6.6, 1.6), BLACK)
		_collision(foot, Vector3(1.34, 6.6, 1.6))
		_signs.box(foot + Vector3(-s * 0.58, 0, 0.83), Vector3(0.138, 6.58, 0.062), MINT)
		for i: int in range(5):
			_signs.box(
				foot + Vector3(0, 0.87 - i * 0.68, 0.85),
				Vector3(0.89, 0.27, 0.084),
				RED,
				Basis(Vector3.BACK, 0.41)
			)
	_solid.box(p, Vector3(22.96, 2.38, 1.72), BLACK)
	_signs.box(p + Vector3(0, -1.175, 0.86), Vector3(22.96, 0.105, 0.065), RED)
	_letter(p + Vector3(-1.85, 0.025, 0.89), "SOLSTICE", 0.0156, WHITE)
	_letter(p + Vector3(3.57, -0.12, 0.89), "R A C E W A Y", 0.0065, MINT, false)
	for s: float in [-1.0, 1.0]:
		for i: int in range(6):
			_signs.box(
				p + Vector3(s * (6.19 + i * 0.925), 0, 0.885),
				Vector3(0.53, 2.32, 0.035),
				RED if i % 3 else GOLD,
				Basis(Vector3.BACK, -0.31)
			)


func _decorate() -> void:
	for s: float in [-1.0, 1.0]:
		for i: int in range(11):
			var foot: Vector3 = Vector3(s * 13.2, 0, 139.0 - i * 8.1)
			var color: Color = RED if i % 2 else MINT
			_solid.tube(foot, foot + Vector3.UP * 7.7, 0.071, 0.05, BLACK, 6)
			_signs.box(foot + Vector3(s * 0.72, 5.08, 0), Vector3(1.32, 5.05, 0.047), color)
			for k: int in range(3):
				_signs.box(
					foot + Vector3(s * 0.72, 6.68 - k * 0.59, 0.045),
					Vector3(1.35, 0.24, 0.045),
					BLACK,
					Basis(Vector3.BACK, 0.34 * s)
				)
		for i: int in range(26):
			var p: Vector3 = Vector3(s * 11.74, 0.435, 145.0 - i * 3.45)
			_solid.box(p, Vector3(0.61, 0.89, 3.47), BLACK if i % 5 < 3 else RED)
			_signs.box(p + Vector3(-s * 0.31, 0.28, 0), Vector3(0.025, 0.078, 3.45), WHITE)
		_collision(Vector3(s * 11.74, 0.43, 101.875), Vector3(0.61, 0.9, 89.7))
	for s: float in [167.0, 194.0, 221.0, 690.0, 717.0, 744.0]:
		var p: Vector3 = Track.point(s, -10.65, 1.15)
		_solid.box(p, Vector3(2.1, 1.44, 0.24), BLACK)
		_solid.box(p - Vector3.UP * 0.80, Vector3(0.13, 0.72, 0.12), METAL)
		var n: int = 150 - 50 * (int((s - 167.0 if s < 500.0 else s - 690.0) / 27.0))
		_letter(p + Vector3.BACK * 0.15, str(n), 0.0105, WHITE)
