extends SceneTree

# Run with godot --headless --fixed-fps 60 --script res://tests/drive.gd
const Car = preload("res://scripts/car_controller.gd")
const CameraRig = preload("res://scripts/chase_camera.gd")
const Timing = preload("res://scripts/lap_timer.gd")
const Track = preload("res://scripts/layout.gd")
const MAIN = preload("res://scenes/main.tscn")
var race: Node3D
var car: Car
var camera: CameraRig
var timing: Timing
var tick: int = 0
var peak_height: float = 0.0
var peak_score: float = 0.0
var landed: bool = false
var flew: bool = false
var failed: bool = false
var progress: float = 14.0
var max_error: float = 0.0
var zero_to_hundred: float = 0.0
var gears_seen: Array[int] = []
var previous_mode: int = 0


func _initialize() -> void:
	race = MAIN.instantiate() as Node3D
	root.add_child(race)
	car = race.get_node("Car") as Car
	camera = race.get_node("ChaseCamera") as CameraRig
	timing = race.get_node("LapTimer") as Timing
	print(
		"Engine ",
		Engine.get_version_info()["string"],
		" / ",
		ProjectSettings.get_setting("physics/3d/physics_engine")
	)


func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error("Tick %d: %s" % [tick, message])
		failed = true


func _place(x: float, z: float, reverse: bool = false) -> void:
	car.transform = Transform3D(Basis(Vector3.UP, PI if reverse else 0.0), Vector3(x, 0.54, z))
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	peak_height = 0.0
	flew = false
	landed = false


func _physics_process(delta: float) -> bool:
	tick += 1
	_check(
		car.position.is_finite() and car.linear_velocity.is_finite(),
		"Invalid transform or velocity"
	)
	if failed:
		quit(1)
		return false
	if tick == 40:
		_check(
			car.grounded == 4 and absf(car.position.y - 0.537) < 0.02, "Suspension did not settle"
		)
		_check(car.gear == 0 and car.rays.size() == 4, "Expected neutral and four wheel rays")
	if tick in [44, 60, 76]:
		previous_mode = camera.mode
		Input.action_press("switch_camera")
	if tick in [49, 65, 81]:
		Input.action_release("switch_camera")
		_check(camera.mode == (previous_mode + 1) % 3, "Camera did not cycle")
	if tick == 95:
		Input.action_press("accelerate")
	if tick > 95 and car.speed_kph >= 100.0 and zero_to_hundred == 0.0:
		zero_to_hundred = (tick - 95) * delta
	if tick == 600:
		_check(
			car.speed_kph > 105.0 and car.gear >= 2 and car.forward_speed > 0.0,
			"Launch or automatic upshift failed"
		)
		_check(timing.active and timing.next_gate == 1, "Start gate missed")
		print("0-100 km/h %.2f s, gear %d" % [zero_to_hundred, car.gear])
		Input.action_release("accelerate")
		Input.action_press("brake")
	if tick == 1120:
		_check(car.gear == -1 and car.forward_speed < -2.0, "Braking/reverse failed")
		Input.action_release("brake")
		Input.action_press("reset_car")
	if tick == 1124:
		Input.action_release("reset_car")
		_check(
			car.position.distance_to(Vector3(0, 0.56, 111)) < 0.2 and not timing.active,
			"Reset failed"
		)
	if tick == 1160:
		_place(38, 42)
		Input.action_press("accelerate")
	if tick == 1436:
		Input.action_press("steer_right")
	if tick == 1450:
		Input.action_press("handbrake")
	if tick == 1524:
		Input.action_release("handbrake")
	if tick == 1549:
		Input.action_release("steer_right")
	if tick == 1600:
		Input.action_release("accelerate")
	if tick > 1450 and tick < 1850:
		peak_score = maxf(peak_score, car.drift_points)
	if tick == 1850:
		_check(
			peak_score > 80.0 and absf(car.slip_angle) < 0.10, "Drift initiation or recovery failed"
		)
		print("Drift %.0f pts, exit angle %.2f deg" % [peak_score, rad_to_deg(car.slip_angle)])
		Input.action_press("reset_car")
	if tick in [1854, 2874, 3894]:
		Input.action_release("reset_car")
	if tick == 1890:
		_place(Track.RAMP_A.x, 57)
		Input.action_press("accelerate")
	if tick == 2910:
		_place(Track.RAMP_B.x, -52, true)
		Input.action_press("accelerate")
	if tick > 1890 and tick < 3890:
		peak_height = maxf(peak_height, car.position.y)
		if car.grounded == 0 and car.position.y > 2.0:
			flew = true
		if flew and car.grounded == 4 and car.global_basis.y.y > 0.95:
			landed = true
	if tick in [2870, 3890]:
		print("Jump apex %.2f m, landed: %s" % [peak_height, landed])
		_check(flew and landed and peak_height > 3.0, "Ramp launch or landing failed")
		Input.action_release("accelerate")
		Input.action_press("reset_car")
	if tick == 3930:
		# A rolling start fits an upshift sweep onto the short straight.
		car.linear_velocity = Vector3.FORWARD * 77.0
		Input.action_press("accelerate")
	if car.gear > 0 and not gears_seen.has(car.gear):
		gears_seen.append(car.gear)
	if tick == 4070:
		_check(gears_seen.size() == 6 and car.gear == 6, "High gear sweep failed")
		_check(camera.fov > 62.0, "Speed FOV did not expand")
		print("Gears exercised ", gears_seen)
		Input.action_release("accelerate")
		Input.action_press("reset_car")
	if tick == 4074:
		Input.action_release("reset_car")
	if tick >= 4110:
		_drive_lap()
	if timing.lap == 2:
		print("Lap %.2f s, maximum deviation %.2f m" % [timing.best, max_error])
		_check(timing.best > 25.0 and max_error < 8.5, "Invalid lap")
		if not failed:
			print("PASS")
		quit(1 if failed else 0)
	if tick > 13000:
		_check(false, "Lap timeout, next gate %d, position %s" % [timing.next_gate, car.position])
	return false


# Pure pursuit follows the course using only the same input actions as the player.
func _drive_lap() -> void:
	var p: Vector2 = Vector2(car.position.x, car.position.z)
	var step: float = 0.1
	for i: int in range(8):
		if (
			p.distance_squared_to(Track.route(progress + step))
			>= p.distance_squared_to(Track.route(progress))
		):
			break
		progress += step
	var deviation: float = p.distance_to(Track.route(progress))
	max_error = maxf(max_error, deviation)
	var aim: Vector2 = Track.route(progress + 16.0) - p
	var local: Vector3 = car.global_basis.transposed() * Vector3(aim.x, 0, aim.y)
	var steer: float = clampf(2.0 * 2.64 * local.x / aim.length_squared() / 0.29, -1.0, 1.0)
	Input.action_press("steer_right", maxf(0.0, steer))
	Input.action_press("steer_left", maxf(0.0, -steer))
	Input.action_press("accelerate", clampf((85.0 - car.speed_kph) * 0.08, 0.0, 1.0))
