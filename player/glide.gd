extends Node
## The two axes are distance down the room and lateral offset. Units are metres and seconds.
## Sweep a point inside the radius-inset walls. No transform from the camera enters here.

signal bounced

@export_range(0.5, 16.0, 0.1) var drag: float = 6.0
@export_range(0.1, 1.0, 0.01) var rebound_retention: float = 0.85
@export_range(0.2, 1.0, 0.05) var body_radius: float = 0.45
@export_range(0.01, 0.5) var stop_speed: float = 0.06

var point := Vector2.ZERO
var velocity := Vector2.ZERO
var bounds: Rect2


func reset(length: float, width: float, start: Vector2) -> void:
	bounds = Rect2(0.0, -width * 0.5, length, width).grow(-body_radius)
	point = start.clamp(bounds.position, bounds.end)
	velocity = Vector2.ZERO


func at_rest() -> bool:
	return velocity == Vector2.ZERO


func _wall_distances(direction: Vector2, at: Vector2) -> Vector2:
	var d := Vector2(INF, INF)
	for axis in 2:
		var component := direction[axis]
		if component > 0.000001:
			d[axis] = (bounds.end[axis] - at[axis]) / component
		elif component < -0.000001:
			d[axis] = (bounds.position[axis] - at[axis]) / component
	return d


## Stop at the first impact OR the actual stopping point for a weak shot.
func forecast(v: Vector2) -> Vector2:
	return forecast_from(point, v)


func forecast_from(at: Vector2, v: Vector2) -> Vector2:
	if v.length() <= stop_speed:
		return at
	var direction := v.normalized()
	var hit := _wall_distances(direction, at)
	var runout := (v.length_squared() - stop_speed * stop_speed) / (2.0 * drag)
	return at + direction * minf(runout, minf(hit.x, hit.y))


func step(delta: float) -> void:
	var remaining := delta
	while remaining > 0.0000001 and not at_rest():
		var speed := velocity.length()
		if speed <= stop_speed:
			velocity = Vector2.ZERO
			break
		var direction := velocity / speed
		var dt := minf(remaining, (speed - stop_speed) / drag)
		var run := dt * (speed - 0.5 * drag * dt)
		var hit := _wall_distances(direction, point)
		var distance := minf(hit.x, hit.y)
		point = (point + direction * minf(run, distance)).clamp(bounds.position, bounds.end)
		if distance > run:
			velocity = direction * (speed - drag * dt) if dt >= remaining else Vector2.ZERO
			break
		# Solve for the time of contact, then use the rest of this tick after the rebound.
		var impact_speed := sqrt(maxf(0.0, speed * speed - 2.0 * drag * distance))
		remaining -= 2.0 * distance / (speed + impact_speed)
		if hit.x <= distance + 0.00001:
			direction.x *= -1.0
		if hit.y <= distance + 0.00001:
			direction.y *= -1.0
		velocity = direction * impact_speed * rebound_retention
		bounced.emit()
