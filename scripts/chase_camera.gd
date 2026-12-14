extends Camera3D

enum View { FAR, NEAR, HOOD }
const Car = preload("res://scripts/car_controller.gd")

@export var target: Car
var mode: View = View.FAR
var _heading: float = 0.0
var _height: float = 0.0
var _snap: bool = true


func _ready() -> void:
	if target != null:
		target.respawned.connect(_reset)


func _reset() -> void:
	_snap = true


func _process(delta: float) -> void:
	if target == null:
		return
	if Input.is_action_just_pressed(&"switch_camera"):
		mode = ((mode + 1) % 3) as View
		_snap = true
	var speed: float = smoothstep(25.0, 205.0, target.speed_kph)
	var forward: Vector3 = -target.global_basis.z
	var course: Vector3 = forward.slide(Vector3.UP).normalized()
	if target.forward_speed > 3.0:
		var motion: Vector3 = target.linear_velocity.slide(Vector3.UP).normalized()
		course = course.lerp(motion, 0.38).normalized()
	var goal: float = atan2(-course.x, -course.z)
	var blend: float = 1.0 if _snap else (1.0 - exp(-8.5 * delta))
	_heading = lerp_angle(_heading, goal, blend)
	_height = lerpf(_height, target.global_position.y, blend)
	var fov_base: float = 60.0
	if mode == View.HOOD:
		global_transform = (
			target.global_transform
			* Transform3D(Basis(Vector3.RIGHT, -0.085), Vector3(0, 0.82, -0.71))
		)
		fov_base = 72.0
	else:
		var far_view: bool = mode == View.FAR
		var distance: float = 6.38 if far_view else 5.18
		var elevation: float = 2.08 if far_view else 1.40
		var dir: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _heading)
		var focus: Vector3 = target.global_position
		focus.y = _height
		global_position = focus - dir * (distance + speed * 0.52) + Vector3.UP * elevation
		var look: Vector3 = focus + dir * 4.7 + Vector3.UP * (0.14 if far_view else 0.38)
		look.y += clampf(forward.y * 2.5, -0.38, 0.42)
		look_at(look)
		fov_base = 57.0 if far_view else 61.0
	fov = lerpf(fov, fov_base + speed * 9.0, blend)
	_snap = false
