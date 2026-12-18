extends Node
## Scale only simulated time. Input, camera response and tap/hold clocks use wall time.
@export_group("Travel")
@export_range(1, 100, 1) var threshold := 20.0
## Extra m/s at which we are halfway between full time and the lower limit.
@export_range(1, 100, 1) var falloff := 25.0
@export_range(0.05, 1, 0.01) var minimum_scale := 0.25
@export_group("Throw")
@export_range(0.05, 1, 0.01) var throw_scale := 0.24
@export_range(0.1, 4, 0.05) var horizon := 1.5
var scale := 1.0
var aligned := false
var peak := 0.0
var average := 0.0
var _moving_time := 0.0


func reset() -> void:
	scale = 1.0
	aligned = false
	peak = 0.0
	average = 0.0
	_moving_time = 0.0


func record(speed: float, dt: float) -> void:
	if speed <= 0 or dt <= 0:
		return
	peak = maxf(peak, speed)
	_moving_time += dt
	average += (speed - average) * dt / _moving_time


func travel_scale(speed: float) -> float:
	return minimum_scale + (1.0 - minimum_scale) / (1.0 + maxf(0, speed - threshold) / falloff)


func refresh(rig) -> void:
	aligned = rig.swinging() and rig.line.target >= 0 and _on_course(rig)
	scale = travel_scale(rig.motion.velocity.length())
	if aligned:
		scale = minf(scale, throw_scale)


## Coast after a hypothetical cut. Stop at the first obstruction or body contact.
## Sample drag, then solve the relative sweep inside each interval to avoid tunneling.
func _on_course(rig) -> bool:
	var pair = rig.targets.live
	var a = pair.bodies[rig.line.target]
	var b = pair.bodies[1 - rig.line.target]
	if a.at_rest() or a.velocity.dot(b.point - a.point) <= 0:
		return false
	var actors := [a, b, rig.motion]
	var distances := Vector3.ZERO
	var speeds := Vector3.ZERO
	var previous := PackedVector2Array()
	for i in 3:
		var actor = actors[i]
		speeds[i] = actor.velocity.length()
		distances[i] = actor.point.distance_to(actor.forecast(actor.velocity))
		previous.append(actor.point)
	var next := previous.duplicate()
	for k in range(1, 13):
		var dt := horizon * k / 12.0
		var stop := 1.0
		for i in 3:
			if speeds[i] <= actors[i].stop_speed:
				continue
			var actor = actors[i]
			var travel: float = actor._distance(speeds[i], actor._speed_after(speeds[i], dt))
			next[i] = actor.point + actor.velocity.normalized() * travel
			if travel > distances[i] + 0.0001:
				var prior: float = previous[i].distance_to(actor.point)
				stop = minf(stop, (distances[i] - prior) / maxf(0.00001, travel - prior))
		var contact := _impact(previous, next, actors, 0, 1)
		stop = minf(stop, _impact(previous, next, actors, 0, 2))
		stop = minf(stop, _impact(previous, next, actors, 1, 2))
		if contact <= stop:
			return true
		if stop < 1:
			return false
		previous = next.duplicate()
	return false


func _impact(
	start: PackedVector2Array, end: PackedVector2Array, actors: Array, i: int, j: int
) -> float:
	var separation := start[i] - start[j]
	var relative := (end[i] - end[j]) - separation
	var closing := -separation.dot(relative)
	if closing <= 0.0:
		return INF
	var radius: float = actors[i].body_radius + actors[j].body_radius
	var c := separation.length_squared() - radius * radius
	var disc := closing * closing - relative.length_squared() * c
	if disc < 0:
		return INF
	return maxf(0.0, c / (closing + sqrt(disc)))
