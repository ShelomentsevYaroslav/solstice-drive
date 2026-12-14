extends Node3D

const Car = preload("res://scripts/car_controller.gd")
@onready var car: Car = get_parent() as Car
@onready var smoke: Array[CPUParticles3D] = [$Left, $Right]


func _ready() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.colors = PackedColorArray(
		[Color(0.93, 0.90, 0.85, 0.30), Color(0.89, 0.91, 0.95, 0.0)]
	)
	var size: Curve = Curve.new()
	size.add_point(Vector2(0, 0.23))
	size.add_point(Vector2(1, 1))
	for emitter: CPUParticles3D in smoke:
		emitter.local_coords = false
		emitter.color_ramp = gradient
		emitter.scale_amount_curve = size
		emitter.direction = Vector3.UP
		emitter.spread = 65.0
		emitter.gravity = Vector3(0.4, 0.38, 0.12)
		emitter.initial_velocity_min = 0.35
		emitter.initial_velocity_max = 1.4
		emitter.scale_amount_min = 0.84
		emitter.scale_amount_max = 1.62


func _process(_delta: float) -> void:
	if car == null:
		return
	for i: int in range(2):
		var wheel: int = i + 2
		smoke[i].emitting = car.contacts[wheel] and car.slip[wheel] > 0.29
		if smoke[i].emitting:
			smoke[i].global_position = car.hits[wheel] + Vector3.UP * 0.09
