extends RefCounted

const RADIUS: float = 92.0
const STRAIGHT: float = 250.0
const HALF: float = STRAIGHT * 0.5
const LENGTH: float = 2.0 * STRAIGHT + TAU * RADIUS
const WIDTH: float = 18.0
const PAD: Vector2 = Vector2(59.0, 0.0)
const PAD_RADIUS: float = 54.0
const FINISH: float = 38.0
const RAMP_A: Vector2 = Vector2(-19.0, -29.0)
const RAMP_B: Vector2 = Vector2(148.0, 36.0)


# Distance is measured clockwise from the start of the west straight.
static func route(s: float) -> Vector2:
	s = fposmod(s, LENGTH)
	if s < STRAIGHT:
		return Vector2(0, HALF - s)
	s -= STRAIGHT
	if s < PI * RADIUS:
		var angle: float = s / RADIUS
		return Vector2(RADIUS * (1.0 - cos(angle)), -HALF - RADIUS * sin(angle))
	s -= PI * RADIUS
	if s < STRAIGHT:
		return Vector2(2.0 * RADIUS, s - HALF)
	var a: float = (s - STRAIGHT) / RADIUS
	return Vector2(RADIUS * (1.0 + cos(a)), HALF + RADIUS * sin(a))


static func right(s: float) -> Vector2:
	var v: Vector2 = (route(s + 0.1) - route(s - 0.1)).normalized()
	return Vector2(-v.y, v.x)


static func point(s: float, across: float, height: float) -> Vector3:
	var p: Vector2 = route(s) + right(s) * across
	return Vector3(p.x, height, p.y)
