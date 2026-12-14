@tool
extends RefCounted

const Geo = preload("res://scripts/geometry.gd")
const WHITE: Color = Color("fff3dc")
const RED: Color = Color("ff4a26")
const BLUE: Color = Color("158785")
const INK: Color = Color("202438")
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var nature: Geo = Geo.new()
var distant: Geo = Geo.new()
var venues: Geo = Geo.new()
var water: Geo = Geo.new()
var _parent: StaticBody3D


func build(parent: StaticBody3D) -> void:
	_parent = parent
	rng.seed = 7343
	_landscape()
	_festival()
	for i: int in range(27):
		_palm(Vector3(rng.randf_range(-48, -34), 0, 146 - i * 12.7), rng.randf_range(8.0, 17.0))
	for i: int in range(10):
		_palm(Vector3(-16.5 - rng.randf() * 4, 0, 151 - i * 10.0), rng.randf_range(8.0, 14.4))
	for i: int in range(26):
		_palm(Vector3(rng.randf_range(200, 218), 0, 165 - i * 13.4), rng.randf_range(9.0, 15.0))
	for i: int in range(9):
		_palm(Vector3(rng.randf_range(15.7, 21.5), 0, 157 - i * 11.7), rng.randf_range(8.0, 15.5))
	for i: int in range(58):
		var p: Vector3 = Vector3(rng.randf_range(-12, 176), 0, rng.randf_range(234, 277))
		if i % 2 == 0:
			p.z *= -1.0
		_palm(p, rng.randf_range(6.0, 14.5))
	for i: int in range(220):
		var p: Vector3 = Vector3(rng.randf_range(-51, -33), 0, rng.randf_range(-213, 221))
		if i % 2 == 0:
			p.x = rng.randf_range(205, 243)
		var r: float = rng.randf_range(0.65, 2.4)
		nature.tube(
			p,
			p + Vector3.UP * r,
			r,
			r * 0.52,
			Color("748548").lerp(Color("264949"), rng.randf()),
			7
		)
	for i: int in range(4):
		var centers: Array[Vector3] = [
			Vector3(-70, 44, -111),
			Vector3(-110, 64, -170),
			Vector3(128, 47, -174),
			Vector3(191, 71, 244)
		]
		_balloon(centers[i], 0.7 + rng.randf() * 0.32, RED if i % 2 == 0 else BLUE)
	nature.build(parent, "Palms")
	venues.build(parent, "Festival")
	var mountains: MeshInstance3D = distant.build(parent, "Skyline", 1.0, 0.0, 0.0, true)
	mountains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.build(parent, "Bay", 0.31, 0.14)


func _landscape() -> void:
	water.box(Vector3(0, -2.15, 0), Vector3(1600, 0.65, 1600), Color("1ea5ac"))
	for i: int in range(270):
		var p: Vector3 = Vector3(rng.randf_range(-304, -55), -1.79, rng.randf_range(-365, 365))
		water.box(p, Vector3(rng.randf_range(3.0, 20.0), 0.015, 0.42), Color("97ede2"))
	for layer: int in range(3):
		var ring: Array[Vector3] = []
		var r: float = 670.0 - layer * 123.0
		var colors: Array[Color] = [Color("bbbdcc"), Color("8e9bb0"), Color("576e88")]
		for i: int in range(96):
			var a: float = TAU * i / 96.0
			var h: float = (
				(0.25 + 0.66 * absf(sin(a * 4.0 + layer * 7.0))) * rng.randf_range(78.0, 173.0)
			)
			h *= 1.0 - 0.8 * smoothstep(0.3, 1.0, -cos(a))
			ring.append(Vector3(87.0 + r * cos(a), h * (1.0 - layer * 0.23) - 4, r * sin(a)))
		for i: int in range(96):
			var a: Vector3 = ring[i]
			var b: Vector3 = ring[(i + 1) % 96]
			var c: Vector3 = Vector3(b.x * 0.83, -7, b.z * 0.84)
			var d: Vector3 = Vector3(a.x * 0.83, -7, a.z * 0.84)
			var col: Color = colors[layer]
			distant.tri(a, b, c, col.lightened(rng.randf_range(0.03, 0.14)))
			distant.tri(a, c, d, col)
	for i: int in range(104):
		var p: Vector3 = Vector3(rng.randf_range(218, 306), 0, rng.randf_range(-275, 275))
		if i < 45:
			p = Vector3(rng.randf_range(-25, 200), 0, rng.randf_range(-303, -258))
		var h: float = rng.randf_range(12.0, 55.0)
		var radius: float = rng.randf_range(13.0, 27.0)
		var top: Vector3 = p + Vector3.UP * h + Vector3.RIGHT * rng.randf_range(-5, 5)
		var rock: Color = Color("8c5650").lerp(Color("cc895b"), rng.randf())
		nature.tube(p - Vector3.UP * 2, top, radius, radius * 0.57, rock, 7)
		nature.tube(
			top - Vector3.UP * 0.6,
			top + Vector3.UP * 2,
			radius * 0.59,
			radius * 0.46,
			Color("817f42"),
			7
		)
	for i: int in range(12):
		var p: Vector3 = Vector3(-rng.randf_range(84, 230), -1.74, rng.randf_range(-260, 272))
		var h: float = rng.randf_range(8, 21)
		venues.tube(p, p + Vector3.UP * h, 0.12, 0.07, INK, 6)
		venues.tri(
			p + Vector3.UP * h, p + Vector3.UP * 1.1, p + Vector3(h * 0.45, 1.1, h * 0.25), WHITE
		)
		venues.tri(
			p + Vector3.UP * h * 0.82,
			p + Vector3.UP * 1.1,
			p - Vector3(h * 0.29, -1.1, h * 0.16),
			RED
		)
		venues.box(p, Vector3(7, 1.3, 3), WHITE)


func _obstacle(p: Vector3, size: Vector3) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = p
	_parent.add_child(collider, false, Node.INTERNAL_MODE_BACK)


func _palm(p: Vector3, height: float) -> void:
	_obstacle(p + Vector3.UP * 1.35, Vector3(0.49, 2.7, 0.49))
	var tilt: Vector3 = Vector3(rng.randf_range(-1.7, 1.7), 0, rng.randf_range(-1.3, 1.3))
	var mid: Vector3 = p + Vector3.UP * height * 0.51 + tilt * 0.87
	var head: Vector3 = p + Vector3.UP * height + tilt
	nature.tube(p, mid, 0.31, 0.2, Color("816048"), 7)
	nature.tube(mid, head, 0.215, 0.145, Color("684938"), 7)
	for i: int in range(13):
		var a: float = i * 2.40 + rng.randf_range(-0.15, 0.15)
		var dir: Vector3 = Vector3(cos(a), 0, sin(a))
		var across: Vector3 = dir.cross(Vector3.UP)
		var length: float = rng.randf_range(2.8, 5.25)
		var up: float = (i % 3) * 1.44 + 0.38
		var col: Color = Color("124e46").lerp(Color("81933b"), rng.randf())
		for j: int in range(6):
			var t: float = float(j) / 6.0
			var u: float = t + 1.0 / 6.0
			var start: Vector3 = (
				head + dir * length * t + Vector3.UP * (t * up * 1.52 - 3.1 * t * t)
			)
			var end: Vector3 = head + dir * length * u + Vector3.UP * (u * up * 1.52 - 3.1 * u * u)
			var w: float = 0.52 * sin(PI * (t * 0.91 + 0.04))
			for s: float in [-1.0, 1.0]:
				var tip: Vector3 = end + (across * s + dir * 0.43 - Vector3.UP * 0.51) * w
				nature.tri(start, end, tip, col)
				nature.tri(
					start,
					tip,
					start + (across * s - Vector3.UP * 0.48) * w * 0.76,
					col.darkened(0.09)
				)


func _festival() -> void:
	for i: int in range(8):
		var p: Vector3 = Vector3(27, 0, 56 + i * 11)
		_obstacle(p + Vector3.UP * 0.7, Vector3(9.6, 1.4, 9.6))
		var color: Color = WHITE if i % 2 else RED
		for x: float in [-4.6, 4.6]:
			for z: float in [-4.6, 4.6]:
				var foot: Vector3 = p + Vector3(x, 0, z)
				venues.tube(foot, foot + Vector3.UP * 4, 0.085, 0.085, INK, 6)
		venues.box(p + Vector3.UP * 3.86, Vector3(10, 0.43, 10), color)
		venues.tube(p + Vector3.UP * 4, p + Vector3.UP * 7.45, 7.05, 0.1, color, 4)
		venues.box(p + Vector3.UP * 0.7, Vector3(9.6, 1.4, 9.6), INK)
	_obstacle(Vector3(106, 0.41, 123.4), Vector3(55, 0.82, 103.68))
	for i: int in range(36):
		var p: Vector3 = Vector3(84.0, 0, 73.0 + i * 2.88)
		for j: int in range(5):
			var q: Vector3 = p + Vector3(j * 11, 0, 0)
			venues.box(
				q + Vector3.UP * (j + 1) * 0.43, Vector3(11, (j + 1) * 0.86, 2.9), Color("64636c")
			)
	for i: int in range(8):
		var p: Vector3 = Vector3(152.0, 0, -175.0 + i * 14.5)
		_obstacle(p + Vector3.UP * 3.1, Vector3(22, 6.2, 13.8))
		venues.box(p + Vector3.UP * 3.1, Vector3(22, 6.2, 13.8), Color("ede2cf"))
		venues.box(p + Vector3.UP * 5.1, Vector3(22.1, 1.54, 14), INK)
		venues.box(p + Vector3.UP * 6.37, Vector3(24, 0.40, 14.5), RED)
		venues.box(p + Vector3(11, 1.82, 0), Vector3(0.25, 3.52, 11.9), Color("414757"))


func _balloon(p: Vector3, scale: float, color: Color) -> void:
	var levels: Array[Vector2] = [
		Vector2(1.6, 0),
		Vector2(6.9, 6.3),
		Vector2(9.0, 11.8),
		Vector2(8.1, 16.9),
		Vector2(4.5, 20.6),
		Vector2(0, 21.5)
	]
	for i: int in range(16):
		var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0)
		var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 16.0)
		for j: int in range(levels.size() - 1):
			var l: Vector2 = levels[j] * scale
			var h: Vector2 = levels[j + 1] * scale
			var base: Vector3 = p + Vector3.UP * l.y
			var top: Vector3 = p + Vector3.UP * h.y
			venues.quad(
				base + a * l.x,
				base + b * l.x,
				top + b * h.x,
				top + a * h.x,
				color if i % 4 < 2 else WHITE
			)
	venues.box(p + Vector3.DOWN * 2.9, Vector3(2.5, 1.8, 2.5) * scale, INK)
	venues.tube(p, p + Vector3.DOWN * 2.6, 0.16, 0.16, INK)
