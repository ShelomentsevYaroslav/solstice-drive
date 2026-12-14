extends Node

var gas: float = 0.0
var brake: float = 0.0
var steer: float = 0.0
var handbrake: float = 0.0
var reset: bool = false


# Called once at the beginning of each vehicle physics tick.
func sample(delta: float) -> void:
	gas = move_toward(gas, Input.get_action_strength(&"accelerate"), 5.2 * delta)
	brake = move_toward(brake, Input.get_action_strength(&"brake"), 7.5 * delta)
	var target: float = Input.get_axis(&"steer_left", &"steer_right")
	var rate: float = 5.8 if steer * target <= 0.0 else 3.3
	steer = move_toward(steer, target, rate * delta)
	handbrake = move_toward(handbrake, Input.get_action_strength(&"handbrake"), 6.0 * delta)
	reset = Input.is_action_just_pressed(&"reset_car")


func clear() -> void:
	gas = 0.0
	brake = 0.0
	steer = 0.0
	handbrake = 0.0
	reset = false
