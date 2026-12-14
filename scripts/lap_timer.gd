extends Node

const Track = preload("res://scripts/layout.gd")
const Car = preload("res://scripts/car_controller.gd")
const GATES: int = 12

@export var car: Car
var lap: int = 1
var time: float = 0.0
var best: float = 0.0
var active: bool = false
var next_gate: int = 0
var _previous: Vector2


func _ready() -> void:
	if car != null:
		car.respawned.connect(_reset)
		_reset()


func _reset() -> void:
	active = false
	time = 0.0
	next_gate = 0
	_previous = Vector2(car.position.x, car.position.z)


func checkpoint() -> Vector2:
	return Track.route(Track.FINISH + Track.LENGTH * next_gate / GATES)


func _physics_process(delta: float) -> void:
	if car == null:
		return
	if active:
		time += delta
	var p: Vector2 = Vector2(car.global_position.x, car.global_position.z)
	var origin: Vector2 = checkpoint()
	var across: Vector2 = Track.right(Track.FINISH + Track.LENGTH * next_gate / GATES)
	var tangent: Vector2 = Vector2(across.y, -across.x)
	if (
		(p - origin).dot(tangent) >= 0.0
		and (_previous - origin).dot(tangent) < 0.0
		and absf((p - origin).dot(across)) <= 10.0
	):
		if next_gate == 0:
			if active:
				lap += 1
				if best == 0.0 or time < best:
					best = time
			time = 0.0
			active = true
		next_gate = (next_gate + 1) % GATES
	_previous = p
