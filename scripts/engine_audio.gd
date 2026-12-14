extends Node3D

const Car = preload("res://scripts/car_controller.gd")
const RATE: int = 24000

@onready var car: Car = get_parent() as Car
@onready var motor: AudioStreamPlayer = $Motor
@onready var tires: AudioStreamPlayer = $Tires
@onready var wind: AudioStreamPlayer = $Wind


func _ready() -> void:
	if car == null:
		return
	for player: AudioStreamPlayer in [motor, tires, wind]:
		player.stream = _loop(player)
		player.volume_db = -60.0
		if DisplayServer.get_name() != "headless":
			player.play()


# Periodic 4-stroke sound at 3000 RPM, plus two independent filtered noise loops.
func _loop(channel: AudioStreamPlayer) -> AudioStreamWAV:
	var wave: AudioStreamWAV = AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.mix_rate = RATE
	wave.loop_end = RATE
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(RATE * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 318
	var low: float = 0.0
	var high: float = 0.0
	for i: int in range(RATE):
		var t: float = TAU * float(i) / RATE
		var noise: float = rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.055)
		high = lerpf(high, noise, 0.55)
		var value: float
		if channel == motor:
			var phase: float = 25.0 * t + 0.025 * sin(t * 5.0)
			value = 0.25 * sin(2.0 * phase) + 0.41 * sin(4.0 * phase + 0.45 * sin(phase))
			value += 0.17 * sin(8.0 * phase) + 0.075 * sin(12.0 * phase) + 0.05 * sin(17.0 * phase)
			value = tanh(value * 1.7)
		elif channel == tires:
			value = (high - low) * 0.62 + 0.19 * sin(t * 1060.0 + 1.9 * sin(t * 13.0) + low * 3.0)
		else:
			value = low * 1.35
		if channel != motor:
			value *= smoothstep(0.0, 0.01, minf(t, TAU - t))
		bytes.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 31000.0))
	wave.data = bytes
	return wave


func _process(delta: float) -> void:
	if car == null:
		return
	var blend: float = 1.0 - exp(-9.0 * delta)
	motor.pitch_scale = lerpf(motor.pitch_scale, car.rpm / 3000.0, blend)
	motor.volume_db = lerpf(
		motor.volume_db, -22.0 + 8.0 * car.throttle + 3.5 * car.rpm / Car.LIMIT, blend
	)
	var scrub: float = maxf(car.slip[2], car.slip[3])
	tires.pitch_scale = 0.84 + 0.23 * scrub
	tires.volume_db = lerpf(tires.volume_db, linear_to_db(0.001 + 0.38 * scrub), blend)
	wind.volume_db = lerpf(
		wind.volume_db, linear_to_db(0.001 + 0.54 * smoothstep(15.0, 220.0, car.speed_kph)), blend
	)


func _exit_tree() -> void:
	for player: AudioStreamPlayer in [motor, tires, wind]:
		player.stop()
		player.stream = null
