extends Node
## One cable. Live motion and both previews use the same routed force and collision steps.
signal latched
signal dropped
signal loaded
signal launched

enum Mode { SWING, CHARGE, LAUNCH, SIDE }
const Route = preload("res://player/cable_route.gd")
const PlaneXZ = preload("res://player/floor_plane.gd")
const Glide = preload("res://player/glide.gd")
const STEP := 1.0 / 240.0

@export_group("Cable")
@export_range(4, 200, 1) var max_anchor_distance := 56.0
@export_range(20, 200, 1) var player_mass_kg := 80.0
@export_range(500, 10000, 50) var full_tension_n := 4800.0
@export_group("Launch")
@export_range(0.2, 3, 0.05) var full_load_seconds := 1.65
@export_range(0, 0.95, 0.05) var load_resistance := 0.65
@export_range(0.02, 0.8, 0.01) var strain_at_full_load := 0.25
@export_range(0.01, 0.3, 0.01) var minimum_load := 0.06
@export_range(0.1, 4, 0.1) var minimum_speed := 1.0
## Turn the launch guide while charging. Returning to neutral holds the angle.
@export_range(5, 120, 1) var steering_rate := 36.0
@export_range(0.01, 0.5, 0.01) var steering_ramp := 0.14
@export_range(0, 60, 1) var steering_limit := 30.0
@export_group("Carve")
@export_range(0.01, 0.15, 0.005) var swing_strain := 0.035
@export_range(0, 1.5, 0.05) var damping_ratio := 0.82
@export_range(0.5, 3, 0.05) var reel_stall_load := 1.8
@export_range(0, 16, 0.25) var reel_speed := 5.0
@export_range(0.5, 6, 0.1) var minimum_radius := 1.6
## Pull from the powered winch even when closing faster than the spool speed.
@export_range(0, 30, 0.5) var reel_acceleration := 10.0
@export_range(0, 24, 0.5) var arc_push := 8.5
@export_range(0.2, 1.5, 0.05) var preview_seconds := 0.85


class Cable:
	var anchor: Vector3
	var route := Route.new()
	var mode := Mode.SWING
	var reeling := false
	var tension := 0.0
	var rest := 0.0
	var elapsed := 0.0
	var offset_degrees := 0.0
	var turn_rate := 0.0
	var heading := Vector2.ZERO
	var payout := 0.0

	func copy() -> Cable:
		var other := Cable.new()
		other.anchor = anchor
		other.route.copy_from(route)
		other.mode = mode
		other.reeling = reeling
		other.tension = tension
		other.rest = rest
		other.elapsed = elapsed
		other.offset_degrees = offset_degrees
		other.heading = heading
		other.payout = payout
		return other


var line: Cable
var height: float
var motion: Glide
var _probe: Glide
var _hit := Vector2.INF


func setup(glide: Glide, eye_height: float) -> void:
	motion = glide
	height = eye_height
	_probe = Glide.new()
	add_child(_probe)
	_probe.bounced.connect(_record_hit)


func _record_hit() -> void:
	if not _hit.is_finite():
		_hit = _probe.point


func can_reach(anchor: Vector3) -> bool:
	var eye := PlaneXZ.world_at(motion.point, height)
	return anchor.is_finite() and eye.distance_to(anchor) <= max_anchor_distance


func charging() -> bool:
	return line != null and line.mode == Mode.CHARGE


func launching() -> bool:
	return line != null and line.mode == Mode.LAUNCH


func swinging() -> bool:
	return line != null and line.mode in [Mode.SWING, Mode.SIDE]


func side_active() -> bool:
	return line != null and line.mode == Mode.SIDE


func cut() -> void:
	if line != null:
		line = null
		dropped.emit()


func interrupt() -> void:
	if charging() or side_active():
		cut()
	elif line != null:
		line.reeling = false


func catch_at(anchor: Vector3, side := false) -> bool:
	if line != null or not can_reach(anchor):
		return false
	var cable := Cable.new()
	cable.anchor = anchor
	cable.mode = Mode.SIDE if side else Mode.SWING
	if not _route(cable, motion):
		return false
	cable.rest = cable.route.length
	line = cable
	latched.emit()
	return true


func press(anchor: Vector3) -> void:
	if launching() or side_active():
		return
	if line == null and not catch_at(anchor):
		return
	if motion.at_rest():
		line.mode = Mode.CHARGE
		line.turn_rate = 0.0
		line.reeling = false
		line.elapsed = 0.0
		line.tension = 0.0
	else:
		line.reeling = true


func release() -> void:
	if line == null or side_active() or launching():
		return
	line.reeling = false
	if not charging():
		return
	if line.tension >= minimum_load and preview().speed >= minimum_speed:
		_begin_pull(line)
		launched.emit()
	else:
		line.mode = Mode.SWING
		line.tension = 0.0


func _begin_pull(cable: Cable) -> void:
	cable.heading = cable.route.inward.normalized().rotated(deg_to_rad(cable.offset_degrees))
	cable.mode = Mode.LAUNCH
	cable.elapsed = 0.0
	cable.rest = cable.route.length / (1.0 + strain_at_full_load * cable.tension)


func deployed_limit() -> float:
	return max_anchor_distance + (line.payout if line != null else 0.0)


func _route(cable: Cable, body: Glide, hop_step := false) -> bool:
	var previous := cable.route.length
	cable.route.update(cable.anchor, PlaneXZ.world_at(body.point, height), body.field)
	var change := cable.route.length - previous
	# Pay out only the swept hop's share of the routed path. Keep any existing
	# stretch and return the extra reach as soon as the path shortens.
	if hop_step and change > 0.0:
		cable.payout += change
		cable.rest += change
	elif change < 0.0:
		cable.payout = maxf(0.0, cable.payout + change)
	return cable.route.length <= max_anchor_distance + cable.payout


func _hop(cable: Cable, body: Glide, dt: float) -> void:
	if not body.hopping():
		return
	body.step_hop(dt)
	_route(cable, body, true)
	if cable.mode == Mode.SWING or cable.mode == Mode.SIDE:
		cable.rest = minf(cable.rest, cable.route.length)


func _free_step(body: Glide, delta: float) -> void:
	var remaining := delta
	while body.hopping() and remaining > 0.0000001:
		var dt := minf(remaining, STEP)
		remaining -= dt
		body.step_hop(dt)
		body.step(dt)
	if remaining > 0.0000001:
		body.step(remaining)


func _glide_end(body: Glide) -> Vector2:
	while body.hopping() and not _hit.is_finite():
		_free_step(body, STEP)
	return _hit if _hit.is_finite() else body.forecast(body.velocity)


func release_target() -> Vector2:
	if not motion.hopping():
		return motion.forecast(motion.velocity)
	_probe.copy_prediction_state(motion)
	_hit = Vector2.INF
	return _glide_end(_probe)


func _adjust_heading(delta: float, lean: float) -> void:
	# Rate control gives fine adjustments without a spring back to center.
	if is_zero_approx(lean):
		line.turn_rate = 0.0
		return
	var desired := steering_rate * lean * (0.45 + 0.55 * absf(lean))
	if line.turn_rate * desired < 0.0:
		line.turn_rate = 0.0
	line.turn_rate = move_toward(line.turn_rate, desired, steering_rate * delta / steering_ramp)
	line.offset_degrees = clampf(
		line.offset_degrees + line.turn_rate * delta, -steering_limit, steering_limit
	)


func advance(delta: float, lean: float) -> void:
	if line == null:
		_free_step(motion, delta)
		return
	if not _route(line, motion):
		cut()
		_free_step(motion, delta)
		return
	if charging():
		_hop(line, motion, delta)
		motion.advance_clock(delta)
		_adjust_heading(delta, lean)
		var full := line.elapsed >= full_load_seconds
		line.elapsed = minf(line.elapsed + delta, full_load_seconds)
		var amount := line.elapsed / full_load_seconds
		line.tension = amount * (1.0 + load_resistance * (1.0 - amount))
		if not full and amount >= 1.0:
			loaded.emit()
		return
	var remaining := delta
	while remaining > 0.0000001:
		var dt := minf(remaining, STEP)
		remaining -= dt
		if not _tick(line, motion, dt):
			cut()
			_free_step(motion, remaining)
			return


func _tick(cable: Cable, body: Glide, dt: float) -> bool:
	_hop(cable, body, dt)
	if cable.mode == Mode.LAUNCH:
		return _pull(cable, body, dt)
	if not body.at_rest():
		_swing(cable, body, dt)
		body.step(dt)
		var within_range := _route(cable, body)
		cable.rest = minf(cable.rest, cable.route.length)
		return within_range
	body.advance_clock(dt)
	return true


func _swing(cable: Cable, body: Glide, dt: float) -> void:
	var route := cable.route
	var inward := route.inward
	# The take-up spool follows the shortest deployed path, including wraps.
	# It never pays out the meters we already coasted toward the anchor.
	cable.rest = minf(cable.rest, route.length)
	var winching := false
	if cable.reeling:
		var minimum := Vector2(route.fixed_span + minimum_radius, cable.anchor.y - height).length()
		winching = route.length > minimum and reel_speed > 0.0
		var power := clampf((reel_stall_load - cable.tension) / 0.35, 0.0, 1.0)
		cable.rest = minf(cable.rest, maxf(minimum, cable.rest - reel_speed * power * dt))
	var stiffness := full_tension_n / (swing_strain * maxf(cable.rest, 1.0))
	stiffness = minf(stiffness, player_mass_kg * 10000.0)
	var damping := 2.0 * damping_ratio * sqrt(stiffness * player_mass_kg)
	var force := stiffness * (route.length - cable.rest) - damping * body.velocity.dot(inward)
	force = maxf(force, player_mass_kg * reel_acceleration if winching else 0.0)
	cable.tension = force / full_tension_n
	var tangent := inward.normalized().orthogonal()
	var speed := body.velocity.length()
	var alignment := body.velocity.dot(tangent) / maxf(speed, 1.0)
	var weight := minf(1.0, force / (player_mass_kg * 8.0))
	var assist := tangent * alignment * weight * inward.length() * arc_push
	body.velocity += (inward * force / player_mass_kg + assist) * dt


func _acceleration(cable: Cable) -> Vector2:
	var stretch := maxf(0.0, cable.route.length - cable.rest)
	cable.tension = stretch / (maxf(cable.rest, 0.001) * strain_at_full_load)
	# The skates resist sideways force. Only positive work on the selected
	# heading can accelerate the player. The moving anchor bearing cannot steer.
	var along := maxf(0.0, cable.route.inward.dot(cable.heading))
	return cable.heading * (along * cable.tension * full_tension_n / player_mass_kg)


func _pull(cable: Cable, body: Glide, dt: float) -> bool:
	var acceleration := _acceleration(cable)
	if acceleration.is_zero_approx() or body.velocity.dot(acceleration) < 0:
		return false
	var travel := (body.velocity + acceleration * (0.5 * dt)) * dt
	var hit := body._contact(body.point, travel.normalized(), travel.length())
	var fraction := clampf(hit.x / maxf(travel.length(), 0.000000001), 0.0, 1.0)
	body.point = (body.point + travel * fraction).clamp(body.bounds.position, body.bounds.end)
	var in_range := _route(cable, body)
	body.velocity += (acceleration + _acceleration(cable)) * (0.5 * dt * fraction)
	body.advance_clock(dt * fraction)
	cable.elapsed += dt
	if fraction < 1.0:
		if body == _probe:
			_record_hit()
		else:
			body.step(dt * (1.0 - fraction))
	return in_range and fraction >= 1.0 and cable.tension > 0.0 and cable.elapsed < 2.0


func preview() -> Dictionary:
	var points := PackedVector2Array([motion.point])
	if line == null:
		return {"points": points, "speed": motion.velocity.length()}
	var cable := line.copy()
	_probe.copy_prediction_state(motion)
	_hit = Vector2.INF
	_route(cable, _probe)
	if charging():
		_begin_pull(cable)
	var powered := cable.mode == Mode.LAUNCH
	var ticks := ceili((2.0 if powered else preview_seconds) / STEP)
	for i in ticks:
		var attached := _tick(cable, _probe, STEP)
		if _hit.is_finite():
			points.append(_hit)
			break
		if not attached or (_probe.at_rest() and not _probe.hopping()):
			points.append(_probe.point)
			break
		if i % 8 == 7:
			points.append(_probe.point)
	if powered and not _hit.is_finite():
		points.append(_glide_end(_probe))
	return {"points": points, "speed": _probe.velocity.length()}
