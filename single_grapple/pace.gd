extends Node
## Scale only simulated time. Input, camera response and tap/hold clocks use wall time.
signal accent(gold: bool)
@export_group("Enemy catch")
@export_range(1, 100, 1) var threshold := 20.0
@export_range(0.05, 1, 0.01) var catch_scale := 0.22
@export_range(0.05, 2, 0.05) var hold_seconds := 0.35
@export_range(0.05, 2, 0.05) var recovery_seconds := 0.55
@export_group("Throw")
@export_range(0.05, 1, 0.01) var throw_scale := 0.12
@export_range(0.1, 4, 0.05) var horizon := 1.5
var flash := 0.0
var scale := 1.0
var aligned := false
var peak := 0.0
var average := 0.0
var _tracked
var _remaining := 0.0
var _cooldown := 0.0
var _moving_time := 0.0


func reset() -> void:
	_tracked = null
	_remaining = 0
	_cooldown = 0
	flash = 0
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


func refresh(rig, real_dt := 0.0) -> void:
	flash = maxf(0, flash - real_dt * 3.0)
	_cooldown = maxf(0, _cooldown - real_dt)
	var catching: bool = rig.swinging() and not rig.side_active() and rig.line.target >= 0
	if not catching:
		_tracked = null
		_remaining = 0
		aligned = false
		scale = 1.0
		flash = 0.0
		return
	var fresh: bool = _tracked != rig.line
	if fresh:
		_tracked = rig.line
		_remaining = (
			hold_seconds + recovery_seconds if rig.motion.velocity.length() > threshold else 0.0
		)
		_cooldown = 0
	else:
		_remaining = maxf(0, _remaining - real_dt)
	var previous := aligned
	aligned = _on_course(rig)
	if (aligned and not previous and _cooldown <= 0) or (fresh and _remaining > 0):
		flash = 1
		accent.emit(aligned)
		if aligned:
			_cooldown = 0.35
	scale = lerpf(1.0, catch_scale, smoothstep(0, recovery_seconds, _remaining))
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
