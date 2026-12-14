extends RigidBody3D

signal respawned

const Driver = preload("res://scripts/driver_input.gd")
const RATIOS: Array[float] = [3.18, 3.24, 2.19, 1.63, 1.29, 1.05, 0.86]
const FINAL_DRIVE: float = 3.73
const IDLE: float = 900.0
const LIMIT: float = 7700.0
const WHEEL_RPM: float = 60.0 / TAU

@export_group("Suspension")
@export_range(0.28, 0.40, 0.005) var radius: float = 0.345
@export_range(0.30, 0.60, 0.01) var rest_length: float = 0.45
@export_range(18000.0, 85000.0, 500.0) var spring_rate: float = 40500.0
@export_range(1200.0, 8000.0, 50.0) var bump_damping: float = 3550.0
@export_range(1200.0, 8000.0, 50.0) var rebound_damping: float = 4250.0
@export_group("Handling")
@export var peak_torque_nm: float = 460.0
@export var brake_force: float = 17200.0
@export var front_grip: float = 1.21
@export var rear_grip: float = 1.25
@export_range(0.0, 1.0) var countersteer: float = 0.59
@export_range(15.0, 45.0) var max_steer_deg: float = 33.0

var length_m: Array[float] = [0.45, 0.45, 0.45, 0.45]
var tread_speed: Array[float] = [0.0, 0.0, 0.0, 0.0]
var contacts: Array[bool] = [false, false, false, false]
var hits: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var slip: Array[float] = [0.0, 0.0, 0.0, 0.0]
var speed_kph: float = 0.0
var forward_speed: float = 0.0
var rpm: float = IDLE
var gear: int = 0
var steer_angle: float = 0.0
var slip_angle: float = 0.0
var drift_points: float = 0.0
var drifting: bool = false
var braking: float = 0.0
var throttle: float = 0.0
var grounded: int = 0
var local_accel: Vector3 = Vector3.ZERO

var _spawn: Transform3D
var _prev_velocity: Vector3 = Vector3.ZERO
var _shift_time: float = 0.0
var _drift_grace: float = 0.0
var _reverse: bool = false
var _direction_timer: float = 0.0
var _drive_force: float = 0.0

@onready var driver: Driver = $Driver
@onready var rays: Array[RayCast3D] = [$FrontLeft, $FrontRight, $RearLeft, $RearRight]


func _ready() -> void:
	_spawn = global_transform
	for ray: RayCast3D in rays:
		ray.target_position = Vector3.DOWN * (radius + rest_length)
		ray.add_exception(self)


func _physics_process(delta: float) -> void:
	driver.sample(delta)
	if (
		driver.reset
		or global_position.y < -8.0
		or absf(global_position.x) > 400.0
		or absf(global_position.z) > 460.0
	):
		_reset_car()
		return
	var axes: Basis = global_basis.orthonormalized()
	var local_velocity: Vector3 = axes.transposed() * linear_velocity
	local_accel = local_accel.lerp(
		axes.transposed() * (linear_velocity - _prev_velocity) / delta, 1.0 - exp(-10.0 * delta)
	)
	_prev_velocity = linear_velocity
	forward_speed = -local_velocity.z
	speed_kph = Vector2(local_velocity.x, local_velocity.z).length() * 3.6
	slip_angle = atan2(local_velocity.x, maxf(3.0, absf(forward_speed)))
	_update_steering(delta)
	_update_gearbox(delta)
	grounded = 0
	for i: int in range(4):
		_wheel(i, axes, delta)
	var planar: Vector3 = linear_velocity.slide(Vector3.UP)
	apply_central_force(-planar * (0.50 * planar.length() + 8.5))
	if grounded >= 2:
		apply_central_force(-axes.y * minf(4300.0, 1.1 * forward_speed * forward_speed))
		# Yaw damping increases as the rear tires recover, to limit snap-back.
		var yaw: float = angular_velocity.dot(axes.y)
		var recovery: float = smoothstep(0.27, 0.83, absf(slip_angle))
		apply_torque(-axes.y * yaw * (1050.0 + 4200.0 * recovery))
	_score_drift(delta)


func _update_steering(delta: float) -> void:
	var limit: float = deg_to_rad(max_steer_deg) / (1.0 + 0.034 * absf(forward_speed))
	var assistance: float = countersteer * smoothstep(3.0, 12.0, forward_speed)
	var correction: float = clampf(slip_angle * assistance, -0.37, 0.37)
	var target: float = clampf(driver.steer * limit + correction, -0.65, 0.65)
	steer_angle = lerpf(steer_angle, target, 1.0 - exp(-12.0 * delta))


func _torque_fraction(revs: float) -> float:
	var rise: float = smoothstep(850.0, 4400.0, revs)
	var fall: float = smoothstep(5450.0, LIMIT, revs)
	return (0.58 + 0.42 * rise) * (1.0 - 0.29 * fall)


func _update_gearbox(delta: float) -> void:
	_shift_time = maxf(0.0, _shift_time - delta)
	if _reverse and driver.gas > 0.05 and forward_speed > -0.6:
		_reverse = false
	if not _reverse and driver.brake > 0.1 and driver.gas < 0.05 and forward_speed < 0.45:
		_direction_timer += delta
		if _direction_timer > 0.28:
			_reverse = true
	else:
		_direction_timer = 0.0
	throttle = driver.brake if _reverse else driver.gas
	braking = driver.gas if _reverse else driver.brake
	if braking > 0.05:
		throttle = 0.0
	if absf(forward_speed) < 0.35 and throttle < 0.05:
		gear = 0
	elif _reverse:
		gear = -1
	else:
		gear = maxi(1, gear)
	var wheel_revs: float = absf(forward_speed) * WHEEL_RPM / radius * FINAL_DRIVE
	if gear > 0 and _shift_time <= 0.0:
		var old_gear: int = gear
		if gear < 6 and wheel_revs * RATIOS[gear] > 7190.0:
			gear += 1
		elif gear > 1 and wheel_revs * RATIOS[gear] < 3550.0:
			gear -= 1
		if gear != old_gear:
			_shift_time = 0.16
	var ratio: float = RATIOS[maxi(0, gear)]
	var target_rpm: float = maxf(IDLE + throttle * 1570.0, wheel_revs * ratio)
	if gear == 0:
		target_rpm = IDLE
	rpm = lerpf(rpm, minf(target_rpm, LIMIT), 1.0 - exp(-14.0 * delta))
	var clutch: float = 0.16 if _shift_time > 0.07 else 1.0
	_drive_force = (
		throttle
		* clutch
		* peak_torque_nm
		* _torque_fraction(rpm)
		* ratio
		* FINAL_DRIVE
		* 0.90
		/ radius
	)
	if _reverse:
		_drive_force *= -0.56 * (1.0 - smoothstep(10.0, 15.0, -forward_speed))
	if target_rpm >= LIMIT:
		_drive_force = 0.0


# Linear build-up, peak at ~7 degrees, then a lower sliding plateau.
func _lateral_curve(angle: float, sliding_grip: float) -> float:
	var x: float = absf(angle) / 0.125
	var peak: float = sin(minf(x, 1.0) * PI * 0.5)
	return signf(angle) * peak * lerpf(1.0, sliding_grip, smoothstep(1.0, 4.0, x))


func _wheel(i: int, axes: Basis, delta: float) -> void:
	var ray: RayCast3D = rays[i]
	ray.force_raycast_update()
	contacts[i] = ray.is_colliding() and ray.get_collision_normal().dot(axes.y) > 0.35
	slip[i] = 0.0
	if not contacts[i]:
		length_m[i] = rest_length
		tread_speed[i] = move_toward(tread_speed[i], 0.0, 1.2 * delta)
		return
	grounded += 1
	var front: bool = i < 2
	var point: Vector3 = ray.get_collision_point()
	hits[i] = point
	var normal: Vector3 = ray.get_collision_normal()
	var offset: Vector3 = point - global_position
	var velocity: Vector3 = linear_velocity + angular_velocity.cross(offset - axes * center_of_mass)
	length_m[i] = clampf(ray.global_position.distance_to(point) - radius, 0.09, rest_length)
	var compression: float = rest_length - length_m[i]
	var compression_rate: float = -velocity.dot(normal) / maxf(0.45, normal.dot(axes.y))
	var damper: float = bump_damping if compression_rate > 0.0 else rebound_damping
	var load: float = clampf(
		spring_rate * compression + damper * compression_rate, 0.0, mass * 12.0
	)
	var direction: Vector3 = -axes.z
	if front:
		direction = direction.rotated(axes.y, -steer_angle)
	direction = direction.slide(normal).normalized()
	var right: Vector3 = direction.cross(normal)
	var along: float = velocity.dot(direction)
	var across: float = velocity.dot(right)
	var lock: float = 0.0 if front else driver.handbrake
	tread_speed[i] = along * (1.0 - lock)
	var angle: float = atan2(across, maxf(3.5, absf(along)))
	var mu: float = front_grip if front else rear_grip * (1.0 - 0.76 * lock)
	var side_force: float = -load * mu * _lateral_curve(angle, 0.83 if front else 0.76)
	var stop_force: float = braking * brake_force * (0.31 if front else 0.19)
	stop_force += 195.0 * (1.0 - throttle) + lock * 4100.0
	var rolling: float = clampf(-along * mass * 0.22 / delta, -stop_force, stop_force)
	var drive: float = _drive_force * (0.20 if front else 0.30) * (1.0 - lock)
	var traction: float = maxf(0.01, load * 1.20)
	var longitudinal: float = clampf(rolling + drive, -traction, traction)
	# Combined slip ellipse preserves some cornering authority at full throttle.
	side_force *= sqrt(maxf(0.0, 1.0 - 0.82 * pow(longitudinal / traction, 2.0)))
	var tire: Vector3 = right * side_force + direction * longitudinal
	apply_force(normal * load + tire, offset)
	slip[i] = (
		clampf((absf(angle) - 0.13) * 2.4 + lock * 0.85, 0.0, 1.0)
		* smoothstep(2.5, 9.0, absf(along))
	)


func _score_drift(delta: float) -> void:
	var angle: float = absf(rad_to_deg(slip_angle))
	drifting = (
		grounded >= 2 and forward_speed > 5.0 and speed_kph > 27.0 and angle > 10.0 and angle < 75.0
	)
	if drifting:
		_drift_grace = 1.4
		drift_points += (angle - 6.0) * speed_kph * delta * 0.19
	else:
		_drift_grace -= delta
		if _drift_grace <= 0.0:
			drift_points = 0.0


func _reset_car() -> void:
	global_transform = _spawn
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_velocity = Vector3.ZERO
	local_accel = Vector3.ZERO
	_reverse = false
	_direction_timer = 0.0
	_shift_time = 0.0
	_drift_grace = 0.0
	drifting = false
	drift_points = 0.0
	gear = 0
	rpm = IDLE
	speed_kph = 0.0
	forward_speed = 0.0
	steer_angle = 0.0
	braking = 0.0
	throttle = 0.0
	slip_angle = 0.0
	grounded = 0
	_drive_force = 0.0
	driver.clear()
	contacts.fill(false)
	tread_speed.fill(0.0)
	slip.fill(0.0)
	respawned.emit()
