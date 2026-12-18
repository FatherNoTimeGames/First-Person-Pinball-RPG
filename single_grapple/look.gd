extends Node
## Horizontal view restraint follows the current route. Smooth the reference, never snap the view.
@export_group("Travel")
@export_range(0, 60, 1) var travel_pull := 8.0
@export_range(45, 180, 1) var travel_angle := 165.0
@export_range(45, 180, 1) var tether_angle := 120.0
@export_range(0, 1, 0.01) var tether_bias := 0.65
@export_range(10, 360, 1) var follow_rate := 110.0
@export_group("Enemy")
@export_range(0.1, 1, 0.01) var enemy_sensitivity := 0.72
@export_range(10, 300, 1) var enemy_rate := 95.0
@export_range(10, 150, 1) var enemy_angle := 75.0
@export_range(0, 90, 1) var enemy_pull := 21.0
@export_range(0, 1, 0.01) var enemy_bias := 0.84
var _center := 0.0
var _limit := 180.0
var _active := false


func reset() -> void:
	_active = false
	_limit = 180.0


func _difference(a: float, b: float) -> float:
	return wrapf(b - a, -180, 180)


func step(input, rig, dt: float) -> void:
	var speed: float = rig.motion.velocity.length()
	var attached: bool = rig.line != null
	var enemy: bool = attached and rig.line.target >= 0
	var before: Vector2 = input.angles
	input.step(dt)
	if enemy:
		var turned := Vector2(input.angles.x - before.x, _difference(before.y, input.angles.y))
		input.angles = before + (turned * enemy_sensitivity).limit_length(enemy_rate * dt)
	if not attached and speed < 0.1:
		reset()
		return
	var heading: Vector2 = rig.motion.velocity.normalized()
	var target_limit := travel_angle
	var pull := travel_pull * clampf(speed / 12.0, 0, 1)
	if attached:
		var anchor: Vector2 = rig.line.route.inward.normalized()
		var bias := enemy_bias if enemy else tether_bias
		heading = heading.lerp(anchor, bias) if speed >= 0.1 else anchor
		target_limit = enemy_angle if enemy else tether_angle
		pull = enemy_pull if enemy else travel_pull
	if heading.is_zero_approx():
		return
	var desired := -rad_to_deg(heading.angle())
	if not _active:
		_center = before.y
		_active = true
	var rate := minf(follow_rate, enemy_rate) if enemy else follow_rate
	_center = wrapf(
		_center + clampf(_difference(_center, desired), -rate * dt, rate * dt), -180, 180
	)
	# A new catch can be behind the current camera. Close the cone without a jump.
	_limit = maxf(target_limit, minf(_limit - rate * dt, absf(_difference(_center, before.y))))
	var offset := _difference(_center, before.y) + _difference(before.y, input.angles.y)
	var weight := smoothstep(3.0, _limit, absf(offset))
	if input.angles != before:
		weight *= 0.35
	offset = move_toward(offset, 0.0, weight * pull * dt)
	var yaw := _center + clampf(offset, -_limit, _limit)
	var change := _difference(before.y, yaw)
	if enemy:
		var allowance := sqrt(maxf(0, (enemy_rate * dt) ** 2 - (input.angles.x - before.x) ** 2))
		change = clampf(change, -allowance, allowance)
	input.angles.y = wrapf(before.y + change, -180, 180)
