extends Node
## Horizontal view restraint follows the current route. Smooth the reference, never snap the view.
@export_group("Fixed line")
@export_range(0, 60, 1) var tether_pull := 14.0
@export_range(45, 180, 1) var tether_angle := 100.0
@export_range(0, 1, 0.01) var tether_bias := 0.65
@export_range(10, 360, 1) var follow_rate := 110.0
@export_group("Enemy")
@export_range(0.1, 1, 0.01) var enemy_sensitivity := 0.72
@export_range(10, 300, 1) var enemy_rate := 95.0
@export_range(10, 150, 1) var enemy_angle := 44.0
@export_range(0, 90, 1) var enemy_pull := 68.0
@export_range(0, 1, 0.01) var enemy_bias := 0.78
@export_range(0.01, 0.25, 0.01) var response := 0.06
var steer := 0.0
var _center := 0.0
var _limit := 180.0
var _active := false


func reset() -> void:
	steer = 0.0
	_active = false
	_limit = 180.0


func _difference(a: float, b: float) -> float:
	return wrapf(b - a, -180, 180)


func step(input, rig, dt: float) -> void:
	var speed: float = rig.motion.velocity.length()
	var focus = rig.line
	if (
		rig.enemy_line != null
		and rig.enemy_line.reeling
		and not rig.charging()
		and not rig.launching()
	):
		focus = rig.enemy_line
	var enemy: bool = focus != null and focus.target >= 0
	var before: Vector2 = input.angles
	input.step(dt)
	if focus == null:
		reset()
		return
	if enemy:
		var turned := Vector2(input.angles.x - before.x, _difference(before.y, input.angles.y))
		# Read manual intent before resistance and the angle limit, even at the stop.
		var request := clampf(-turned.y / maxf(0.001, input.degrees_per_second * dt), -1, 1)
		steer = lerpf(steer, request, 1.0 - exp(-dt / response))
		input.angles = before + (turned * enemy_sensitivity).limit_length(enemy_rate * dt)
	else:
		steer = 0.0
	var heading: Vector2 = rig.motion.velocity.normalized()
	var anchor: Vector2 = focus.route.inward.normalized()
	var bias := enemy_bias if enemy else tether_bias
	heading = heading.lerp(anchor, bias) if speed >= 0.1 else anchor
	var target_limit := enemy_angle if enemy else tether_angle
	var pull := enemy_pull if enemy else tether_pull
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
	var weight := smoothstep(1.0, _limit * 0.5, absf(offset))
	if input.angles != before:
		weight *= 0.45
	offset = move_toward(offset, 0.0, weight * pull * dt)
	var yaw := _center + clampf(offset, -_limit, _limit)
	var change := _difference(before.y, yaw)
	if enemy:
		var allowance := sqrt(maxf(0, (enemy_rate * dt) ** 2 - (input.angles.x - before.x) ** 2))
		change = clampf(change, -allowance, allowance)
	input.angles.y = wrapf(before.y + change, -180, 180)
