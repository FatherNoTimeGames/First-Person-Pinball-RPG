extends Node
## The two axes are distance down the room and lateral offset. Units are metres and seconds.
## Sweep the body against the walls and bumpers, independently of the camera.
signal bounced
signal hopped
signal landed

const BumperField = preload("res://room/bumper_field.gd")

## Peak coasting deceleration in m/s². Applies at and above Peak Speed.
@export_range(0.5, 16.0, 0.1) var drag: float = 3.0
## Fraction of peak drag removed as the glide slows. Zero gives constant drag.
@export_range(0.0, 0.8, 0.01) var drag_taper: float = 0.20
@export_range(4.0, 60.0, 1.0) var peak_speed: float = 24.0
@export_range(0.1, 1.0, 0.01) var rebound_retention: float = 0.90
## Multiplier on incoming speed for red bumpers only.
@export_range(1.0, 2.0, 0.05) var bumper_rebound := 1.5
## Each powered bumper must retract before it can fire again. Other contacts still rebound.
@export_range(0.02, 0.5, 0.01) var bumper_reset_seconds := 0.20
@export_range(0.2, 1.0, 0.05) var body_radius: float = 0.45
@export_range(0.01, 0.5) var stop_speed: float = 0.06

@export_group("Hop")
@export_range(0.25, 4.0, 0.05) var hop_distance := 1.65
@export_range(0.08, 0.45, 0.01) var hop_seconds := 0.20

var point := Vector2.ZERO
var velocity := Vector2.ZERO
var bounds: Rect2
var field: BumperField
var _clock := 0.0
var _ready_at := {}
var _hop_direction := Vector2.ZERO
var _hop_elapsed := 0.0


func reset(length: float, width: float, start: Vector2, bumpers: BumperField = null) -> void:
	bounds = Rect2(0.0, -width * 0.5, length, width).grow(-body_radius)
	point = start.clamp(bounds.position, bounds.end)
	field = bumpers
	_clock = 0.0
	_ready_at.clear()
	cancel_hop()
	if field:
		# A custom start may land inside a newly positioned bumper.
		for i in field.centers.size():
			var center := field.centers[i]
			if point.distance_to(center) < field.radii[i] + body_radius:
				var away := (point - center).normalized() if point != center else Vector2.LEFT
				point = center + away * (field.radii[i] + body_radius)
	velocity = Vector2.ZERO


func hopping() -> bool:
	return not _hop_direction.is_zero_approx()


func start_hop(stick: Vector2, facing: Vector2) -> void:
	if hopping() or stick.is_zero_approx():
		return
	var forward := velocity.normalized() if not at_rest() else facing.normalized()
	var right := Vector2(-forward.y, forward.x)
	_hop_direction = (forward * stick.y + right * stick.x).normalized()
	_hop_elapsed = 0.0
	hopped.emit()


func cancel_hop() -> void:
	_hop_direction = Vector2.ZERO
	_hop_elapsed = 0.0


func _land() -> void:
	if hopping():
		cancel_hop()
		landed.emit()


func _hop_travel(t: float) -> float:
	# Integrate a short push and a longer soft landing. Peak at one third.
	return hop_distance * t * t * (6.0 - 8.0 * t + 3.0 * t * t)


func step_hop(dt: float) -> void:
	if not hopping():
		return
	var before := _hop_travel(_hop_elapsed / hop_seconds)
	_hop_elapsed = minf(hop_seconds, _hop_elapsed + dt)
	var travel := maxf(0.0, _hop_travel(_hop_elapsed / hop_seconds) - before)
	var hit := _contact(point, _hop_direction, travel)
	point = (point + _hop_direction * clampf(hit.x, 0.0, travel)).clamp(bounds.position, bounds.end)
	if hit.x <= travel or _hop_elapsed >= hop_seconds - 0.000001:
		_land()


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


## At low speed, deceleration = base + slope * speed. Integrate in closed form
## so a short prediction, a long physics tick and a full coast agree at the knee.
func _speed_after(speed: float, seconds: float) -> float:
	var top_time := maxf(speed - peak_speed, 0.0) / drag
	if seconds <= top_time or drag_taper <= 0.00001:
		return maxf(0.0, speed - drag * seconds)
	var slope := drag * drag_taper / peak_speed
	var offset := drag * (1.0 - drag_taper) / slope
	return maxf(
		0.0, (minf(speed, peak_speed) + offset) * exp(-slope * (seconds - top_time)) - offset
	)


## Integrate v / deceleration(v) between the two speeds, splitting at Peak Speed.
func _distance(speed: float, end: float) -> float:
	if end >= peak_speed or drag_taper <= 0.00001:
		return (speed * speed - end * end) / (2.0 * drag)
	var mid := minf(speed, peak_speed)
	var fast := (speed * speed - mid * mid) / (2.0 * drag)
	var base := drag * (1.0 - drag_taper)
	var slope := drag * drag_taper / peak_speed
	var seconds := log((base + slope * mid) / (base + slope * end)) / slope
	return fast + (mid - end - base * seconds) / slope


## Return distance, normal and cylinder index (-1 for walls).
## A double wall hit reverses both components.
func _contact(at: Vector2, direction: Vector2, limit: float) -> Vector4:
	var walls := _wall_distances(direction, at)
	var distance := minf(walls.x, walls.y)
	if field:
		var bumper := field.sweep(at, direction, body_radius, minf(limit, distance))
		if bumper.x < distance:
			return bumper
	if absf(walls.x - walls.y) < 0.00001:
		return Vector4(distance, -direction.x, -direction.y, -1)
	return Vector4(distance, 1, 0, -1) if walls.x < walls.y else Vector4(distance, 0, 1, -1)


func at_bumper(at: Vector2) -> bool:
	if field:
		for i in field.centers.size():
			if at.distance_to(field.centers[i]) <= field.radii[i] + body_radius + 0.001:
				return true
	return false


func forecast(v: Vector2) -> Vector2:
	return forecast_from(point, v)


func forecast_from(at: Vector2, v: Vector2) -> Vector2:
	if v.length() <= stop_speed:
		return at
	var direction := v.normalized()
	var runout := _distance(v.length(), stop_speed)
	var hit := _contact(at, direction, runout)
	return at + direction * minf(runout, hit.x)


func copy_prediction_state(source) -> void:
	point = source.point
	velocity = source.velocity
	bounds = source.bounds
	field = source.field
	body_radius = source.body_radius
	drag = source.drag
	drag_taper = source.drag_taper
	peak_speed = source.peak_speed
	stop_speed = source.stop_speed
	rebound_retention = source.rebound_retention
	bumper_rebound = source.bumper_rebound
	bumper_reset_seconds = source.bumper_reset_seconds
	_clock = source._clock
	_ready_at = source._ready_at.duplicate()
	hop_distance = source.hop_distance
	hop_seconds = source.hop_seconds
	_hop_direction = source._hop_direction
	_hop_elapsed = source._hop_elapsed


func advance_clock(delta: float) -> void:
	_clock += delta


func _rebound(index: int, time: float) -> float:
	if index < 0 or field.kinds[index] != BumperField.Kind.BUMPER:
		return rebound_retention
	var charged: bool = time >= _ready_at.get(index, 0.0)
	_ready_at[index] = time + bumper_reset_seconds
	return bumper_rebound if charged else rebound_retention


func step(delta: float) -> void:
	advance_clock(delta)
	var remaining := delta
	# Repeated powered impacts can converge on a zero-time loop. Bound solver work
	# in a pathological tick without clamping the outgoing velocity.
	var contacts := 0
	while remaining > 0.0000001 and not at_rest() and contacts < 32:
		var speed := velocity.length()
		if speed <= stop_speed:
			velocity = Vector2.ZERO
			break
		var direction := velocity / speed
		var end := maxf(stop_speed, _speed_after(speed, remaining))
		var run := _distance(speed, end)
		var hit := _contact(point, direction, run)
		point = (point + direction * minf(run, hit.x)).clamp(bounds.position, bounds.end)
		if hit.x > run:
			velocity = direction * end if end > stop_speed else Vector2.ZERO
			break
		# Solve for contact time only on impact. Spend the rest of this tick reflected.
		var lo := 0.0
		var hi := remaining
		for i in 28:
			var t := (lo + hi) * 0.5
			if _distance(speed, _speed_after(speed, t)) < hit.x:
				lo = t
			else:
				hi = t
		var normal := Vector2(hit.y, hit.z)
		var factor := _rebound(int(hit.w), _clock - remaining + hi)
		velocity = direction.bounce(normal) * _speed_after(speed, hi) * factor
		contacts += 1
		remaining -= hi
		_land()
		bounced.emit()
