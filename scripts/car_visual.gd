@tool
extends Node3D

const Geo = preload("res://scripts/geometry.gd")
const Car = preload("res://scripts/car_controller.gd")
const PAINT: Color = Color("ff4815")
const INK: Color = Color("101420")
const TRIM: Color = Color("252a35")
const SILVER: Color = Color("b4c0c6")
const GLASS: Color = Color("182839")
const LED: Color = Color("ff153b")
const WHITE: Color = Color("faf6dc")
const FONT = preload("res://art/BarlowCondensed-BoldItalic.res")

var _car: Car
var _wheels: Array[Node3D] = []
var _spinners: Array[Node3D] = []
var _shell: Node3D
var _lamps: StandardMaterial3D
var _paint: Geo = Geo.new()
var _trim: Geo = Geo.new()
var _glass: Geo = Geo.new()
var _light: Geo = Geo.new()


func _ready() -> void:
	_shell = $Body
	_bodywork()
	_cabin()
	_details()
	_paint.build(_shell, "Enamel", 0.25, 0.32)
	_trim.build(_shell, "Carbon", 0.48, 0.21)
	_glass.build(_shell, "Glass", 0.16, 0.48)
	var leds: MeshInstance3D = _light.build(_shell, "LED", 0.25, 0.10, 1.65)
	_lamps = leds.mesh.surface_get_material(0) as StandardMaterial3D
	_lamps.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	_lamps.emission = Color("ff102b")
	for hub: Node3D in [$WheelFL, $WheelFR, $WheelRL, $WheelRR]:
		_wheels.append(hub)
		_build_wheel(hub, signf(hub.position.x))
	if not Engine.is_editor_hint():
		_car = get_parent() as Car


# Cross sections give the fenders a real wheel opening and a tapered deck.
func _bodywork() -> void:
	var slices: Array[Vector4] = [
		Vector4(-2.22, 0.82, 0.03, -0.30),
		Vector4(-2.04, 0.96, 0.18, -0.34),
		Vector4(-1.78, 1.00, 0.24, -0.34),
		Vector4(-1.72, 1.01, 0.25, -0.09),
		Vector4(-1.60, 1.02, 0.28, 0.105),
		Vector4(-1.44, 1.03, 0.30, 0.181),
		Vector4(-1.30, 1.03, 0.31, 0.202),
		Vector4(-1.12, 1.02, 0.32, 0.164),
		Vector4(-0.96, 1.00, 0.32, 0.042),
		Vector4(-0.89, 0.99, 0.32, -0.14),
		Vector4(-0.85, 0.985, 0.32, -0.35),
		Vector4(0.38, 0.98, 0.355, -0.35),
		Vector4(0.85, 1.02, 0.38, -0.35),
		Vector4(0.89, 1.03, 0.38, -0.14),
		Vector4(0.96, 1.04, 0.38, 0.04),
		Vector4(1.12, 1.055, 0.385, 0.17),
		Vector4(1.32, 1.06, 0.39, 0.202),
		Vector4(1.52, 1.06, 0.39, 0.17),
		Vector4(1.68, 1.045, 0.39, 0.04),
		Vector4(1.75, 1.04, 0.39, -0.14),
		Vector4(1.79, 1.035, 0.38, -0.34),
		Vector4(2.04, 1.0, 0.36, -0.34),
		Vector4(2.17, 0.925, 0.355, -0.28)
	]
	for s: float in [-1.0, 1.0]:
		var last: Array[Vector3] = []
		for row: Vector4 in slices:
			var w: float = s * row.y
			var h: float = row.z
			var z: float = row.x
			var section: Array[Vector3] = [
				Vector3(0, h - 0.032, z),
				Vector3(w * 0.68, h - 0.026, z),
				Vector3(w * 0.91, h, z),
				Vector3(w, h - 0.085, z),
				Vector3(w, row.w, z),
				Vector3(w * 0.69, row.w, z)
			]
			if not last.is_empty():
				for j: int in range(5):
					var batch: Geo = _trim if j == 4 else _paint
					if s > 0.0:
						batch.quad(
							last[j],
							last[j + 1],
							section[j + 1],
							section[j],
							INK if j == 4 else PAINT
						)
					else:
						batch.quad(
							section[j],
							section[j + 1],
							last[j + 1],
							last[j],
							INK if j == 4 else PAINT
						)
			last = section
		_trim.box(Vector3(s * 0.965, -0.341, 0), Vector3(0.14, 0.07, 1.79), INK)
		_trim.box(Vector3(s * 0.89, -0.315, 1.98), Vector3(0.23, 0.085, 0.43), INK)
		_trim.box(Vector3(s * 0.91, -0.327, -2.015), Vector3(0.21, 0.068, 0.44), INK)
	_paint.box(Vector3(0, 0, 2.025), Vector3(1.846, 0.638, 0.29), PAINT)
	_paint.box(Vector3(0, -0.113, -2.105), Vector3(1.645, 0.295, 0.235), PAINT)
	_trim.box(Vector3(0, -0.175, 0.0), Vector3(1.41, 0.30, 4.12), INK)


func _cabin() -> void:
	var panels: Array[Vector3] = [
		Vector3(0.858, 0.284, -1.03),
		Vector3(0.699, 0.735, -0.31),
		Vector3(0.681, 0.785, 0.09),
		Vector3(0.688, 0.758, 0.58),
		Vector3(0.845, 0.341, 1.56)
	]
	for s: float in [-1.0, 1.0]:
		for i: int in range(4):
			var a: Vector3 = panels[i]
			var b: Vector3 = panels[i + 1]
			var mat: Geo = _glass if i == 0 or i == 3 else _trim
			var col: Color = GLASS if mat == _glass else INK
			mat.quad(
				Vector3(0, a.y + 0.026, a.z),
				Vector3(s * a.x, a.y, a.z),
				Vector3(s * b.x, b.y, b.z),
				Vector3(0, b.y + 0.026, b.z),
				col
			)
			var rail: Vector3 = Vector3(s * a.x, a.y, a.z)
			var end: Vector3 = Vector3(s * b.x, b.y, b.z)
			_paint.tube(rail, end, 0.032, 0.035, PAINT, 6)
			_glass.quad(
				rail, end, Vector3(s * 0.87, 0.303, b.z), Vector3(s * 0.87, 0.303, a.z), GLASS
			)
		_paint.tri(
			Vector3(s * 0.69, 0.76, 0.58),
			Vector3(s * 0.92, 0.35, 0.91),
			Vector3(s * 0.87, 0.35, 1.63),
			PAINT
		)
		_trim.tube(
			Vector3(s * 0.69, 0.75, 0.39), Vector3(s * 0.88, 0.31, 0.41), 0.032, 0.045, INK, 5
		)
		_trim.tube(
			Vector3(s * 0.84, 0.34, -0.65), Vector3(s * 1.04, 0.41, -0.59), 0.026, 0.034, INK
		)
		_paint.box(Vector3(s * 1.064, 0.435, -0.58), Vector3(0.213, 0.09, 0.158), PAINT)
		_glass.box(Vector3(s * 1.067, 0.439, -0.497), Vector3(0.164, 0.066, 0.012), SILVER)
		_trim.box(Vector3(s * 0.991, 0.17, 0.35), Vector3(0.023, 0.033, 0.245), INK)
	for i: int in range(5):
		_trim.box(
			Vector3(0, 0.615 - i * 0.049, 1.00 + i * 0.115),
			Vector3(1.43 + i * 0.026, 0.022, 0.067),
			TRIM,
			Basis(Vector3.RIGHT, 0.32)
		)


func _details() -> void:
	# Rear fascia, light signature, ducktail, twin exhausts and diffuser.
	_paint.box(Vector3(0, 0.532, 2.073), Vector3(2.13, 0.019, 0.034), PAINT)
	for side: float in [-1.0, 1.0]:
		_trim.box(
			Vector3(side * 0.605, 0.421, 1.92),
			Vector3(0.055, 0.195, 0.136),
			INK,
			Basis(Vector3.RIGHT, 0.34)
		)
		_trim.box(
			Vector3(side * 1.056, 0.501, 1.982),
			Vector3(0.035, 0.139, 0.32),
			INK,
			Basis(Vector3.RIGHT, -0.16)
		)
	_trim.box(Vector3(0, 0.167, 2.179), Vector3(1.86, 0.211, 0.045), INK)
	_trim.box(
		Vector3(0, 0.322, 2.149), Vector3(1.91, 0.045, 0.17), TRIM, Basis(Vector3.RIGHT, -0.12)
	)
	_trim.box(Vector3(0, -0.246, 2.134), Vector3(1.88, 0.192, 0.154), INK)
	_trim.box(Vector3(0, -0.097, 2.179), Vector3(0.638, 0.184, 0.042), TRIM)
	_trim.box(Vector3(0, -0.089, 2.204), Vector3(0.50, 0.135, 0.016), WHITE)
	_text("S D   •   0 4 3", Vector3(0, -0.083, 2.216), 0.00197, INK)
	_text("S  O  L  S  T  I  C  E", Vector3(0, 0.142, 2.206), 0.00125, SILVER)
	_light.box(Vector3(0, 0.252, 2.207), Vector3(1.807, 0.018, 0.014), LED)
	for s: float in [-1.0, 1.0]:
		_light.box(Vector3(s * 0.639, 0.219, 2.208), Vector3(0.519, 0.034, 0.02), LED)
		# Recessed side intakes and sill accents.
		_trim.quad(
			Vector3(s * 0.997, -0.23, 0.26),
			Vector3(s * 1.023, -0.21, 0.80),
			Vector3(s * 1.021, 0.12, 0.79),
			Vector3(s * 1.005, -0.044, 0.505),
			INK
		)
		_paint.box(Vector3(s * 1.033, -0.321, 0), Vector3(0.019, 0.025, 1.68), PAINT)
		for i: int in range(3):
			_light.box(
				Vector3(s * (0.55 + i * 0.128), 0.165, 2.211),
				Vector3(0.073, 0.085, 0.022),
				LED,
				Basis(Vector3.BACK, -s * 0.45)
			)
		_trim.box(Vector3(s * 0.727, -0.081, 2.18), Vector3(0.355, 0.115, 0.044), INK)
		for j: int in range(3):
			_trim.box(
				Vector3(s * 0.725, -0.042 - j * 0.036, 2.204), Vector3(0.31, 0.008, 0.01), TRIM
			)
		for x: float in [0.657, 0.826]:
			_trim.tube(
				Vector3(s * x, -0.233, 2.154),
				Vector3(s * x, -0.233, 2.269),
				0.077,
				0.077,
				SILVER,
				16
			)
			_trim.tube(
				Vector3(s * x, -0.233, 2.267), Vector3(s * x, -0.233, 2.275), 0.061, 0.061, INK, 16
			)
		_trim.box(Vector3(s * 0.585, 0.027, -2.225), Vector3(0.46, 0.09, 0.025), INK)
		_trim.box(Vector3(s * 0.585, 0.052, -2.244), Vector3(0.428, 0.03, 0.021), WHITE)
		_trim.box(
			Vector3(s * 0.565, 0.267, -1.47),
			Vector3(0.182, 0.016, 0.43),
			TRIM,
			Basis(Vector3.RIGHT, -0.149)
		)
	_trim.box(Vector3(0, -0.183, -2.223), Vector3(1.38, 0.14, 0.029), INK)
	for j: int in range(-5, 6):
		_trim.box(Vector3(0.11 * j, -0.18, -2.244), Vector3(0.018, 0.118, 0.026), TRIM)
	_paint.box(Vector3(0, -0.05, -2.235), Vector3(0.116, 0.044, 0.027), SILVER)
	_trim.box(Vector3(0, -0.314, -2.13), Vector3(1.936, 0.062, 0.34), INK)
	for i: int in range(-2, 3):
		_trim.box(
			Vector3(0.21 * i, -0.302, 2.15),
			Vector3(0.023, 0.133, 0.23),
			TRIM,
			Basis(Vector3.RIGHT, -0.21)
		)


func _text(content: String, p: Vector3, scale_px: float, color: Color) -> void:
	var label: Label3D = Label3D.new()
	label.text = content
	label.font = FONT
	label.font_size = 56
	label.outline_size = 0
	label.modulate = color
	label.pixel_size = scale_px
	label.position = p
	label.double_sided = false
	_shell.add_child(label, false, Node.INTERNAL_MODE_BACK)


func _build_wheel(hub: Node3D, s: float) -> void:
	var spinner: Node3D = Node3D.new()
	hub.add_child(spinner, false, Node.INTERNAL_MODE_BACK)
	_spinners.append(spinner)
	var rim: Geo = Geo.new()
	var tire: Geo = Geo.new()
	var axis: Vector3 = Vector3.RIGHT * s
	tire.tube(-axis * 0.144, axis * 0.144, 0.345, 0.345, Color("14151c"), 32)
	tire.tube(axis * 0.14, axis * 0.157, 0.342, 0.317, TRIM, 32)
	rim.tube(axis * 0.156, axis * 0.16, 0.257, 0.262, SILVER, 32)
	rim.tube(axis * 0.16, axis * 0.165, 0.247, 0.247, INK, 32)
	rim.tube(axis * 0.165, axis * 0.167, 0.194, 0.194, Color("4a4b50"), 24)
	for i: int in range(10):
		var rot: Basis = Basis(axis, i * TAU / 10.0)
		rim.box(
			rot.y * 0.146 + axis * 0.174,
			Vector3(0.022, 0.202, 0.029),
			SILVER,
			rot.rotated(axis, 0.2)
		)
	rim.tube(axis * 0.168, axis * 0.196, 0.067, 0.055, INK, 12)
	rim.tube(axis * 0.196, axis * 0.2, 0.027, 0.027, PAINT, 10)
	rim.build(spinner, "Forged", 0.30, 0.72)
	tire.build(spinner, "Rubber", 0.91)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _car == null:
		return
	var t: float = 1.0 - exp(-15.0 * delta)
	for i: int in range(4):
		var wheel: Node3D = _wheels[i]
		wheel.position.y = lerpf(wheel.position.y, _car.rays[i].position.y - _car.length_m[i], t)
		wheel.rotation.y = -_car.steer_angle if i < 2 else 0.0
		_spinners[i].rotate_x(-_car.tread_speed[i] / _car.radius * delta)
	var g: Vector3 = _car.local_accel / 9.81
	_shell.rotation.z = lerpf(_shell.rotation.z, clampf(g.x * 0.031, -0.045, 0.045), t)
	_shell.rotation.x = lerpf(_shell.rotation.x, clampf(-g.z * 0.023, -0.038, 0.038), t)
	_lamps.emission_energy_multiplier = 2.1 + 6.0 * maxf(_car.braking, _car.driver.handbrake)
