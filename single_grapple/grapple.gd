extends Node
## Movement and enemy cables share one physics step, both live and in prediction.
signal latched
signal dropped
signal enemy_dropped
signal loaded
signal launched

enum Mode { SWING, CHARGE, LAUNCH, SIDE }
const Targets = preload("res://enemies/targets.gd")
const Pair = preload("res://enemies/pair.gd")
const Route = preload("res://player/cable_route.gd")
const PlaneXZ = preload("res://player/floor_plane.gd")
const Glide = preload("res://player/glide.gd")
const CUT_MOVE := 1
const CUT_ENEMY := 2
const STEP := 1.0 / 240.0
const SAMPLE_TICKS := 8
const SAMPLE_SECONDS := STEP * SAMPLE_TICKS

@export_group("Cable")
@export_range(4, 200, 1) var max_anchor_distance := 56.0
@export_range(20, 200, 1) var player_mass_kg := 80.0
@export_range(500, 10000, 50) var full_tension_n := 4800.0
@export_group("Enemy handling")
@export_range(0, 2, 0.01) var steering_strength := 0.9
@export_range(0, 200, 1) var steer_acceleration := 84.0
@export_range(1, 30, 1) var hook_slide_speed := 9.0
@export_group("Side by side")
@export_range(0.05, 2, 0.05) var tow_delay := 0.4
@export_range(0.05, 1, 0.05) var tow_ramp := 0.12
@export_range(0, 350, 1) var tow_acceleration := 225.0
@export_range(2, 12, 0.5) var side_clearance := 5.0
@export_range(0.5, 10, 0.5) var catch_up_rate := 3.5
@export_range(0.5, 15, 0.5) var match_rate := 9.0
@export_group("Launch")
@export_range(0.2, 3, 0.05) var full_load_seconds := 1.65
## Time to bleed the full charge back to zero while retaining the hook.
@export_range(0.2, 6, 0.05) var unload_seconds := 2.0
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
	var target := -1
	var local_hit := Vector2.ZERO
	var look := Vector2.INF
	var sideways := 0.0
	var tow_time := 0.0
	var clock_ratio := 1.0
	var flank := 0.0
	var route := Route.new()
	var mode := Mode.SWING
	var reeling := false
	var loading := false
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
		other.target = target
		other.local_hit = local_hit
		other.look = look
		other.sideways = sideways
		other.tow_time = tow_time
		other.flank = flank
		other.clock_ratio = clock_ratio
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
var enemy_line: Cable
var height: float
var motion: Glide
var targets: Targets
var _probe: Glide
var _hit := Vector2.INF


func setup(glide: Glide, eye_height: float, actors: Targets) -> void:
	targets = actors
	motion = glide
	height = eye_height
	_probe = Glide.new()
	add_child(_probe)
	_probe.bounced.connect(_record_hit)


func _record_hit() -> void:
	if not _hit.is_finite():
		_hit = _probe.point


func _pair(body: Glide) -> Pair:
	return targets.live if body == motion else targets.ghost


func _prepare_probe() -> void:
	_probe.copy_prediction_state(motion)
	targets.ghost.copy_from(targets.live)
	_hit = Vector2.INF


## Direct enemy hits take priority over assist, but a nearer wall, floor
## or cylinder still blocks a shot. Both side pulls use the same test.
func pick(room, eye: Vector3, ray: Vector3, margin: float, reach: float) -> Vector3:
	var distance := targets.live.pick(eye, ray)
	if distance <= reach:
		var direct: Vector3 = room.hit(eye, ray)
		if eye.distance_to(direct) >= distance:
			return eye + ray * distance
		return direct
	var hit: Vector3 = room.hit(eye, ray, margin, reach)
	if (
		hit.is_finite()
		and targets.live.pick(eye, eye.direction_to(hit)) < eye.distance_to(hit) - 0.001
	):
		return room.hit(eye, ray)
	return hit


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


func drop_enemy() -> void:
	if enemy_line != null:
		enemy_line = null
		enemy_dropped.emit()


func interrupt() -> void:
	if enemy_line != null:
		enemy_line.reeling = false
		enemy_line.look = Vector2.INF
		enemy_line.sideways = 0
	if charging() or side_active():
		cut()
	elif line != null:
		line.reeling = false


func catch_at(anchor: Vector3, side := false) -> bool:
	if line != null or not can_reach(anchor):
		return false
	var cable := Cable.new()
	cable.anchor = anchor
	cable.target = targets.live.surface_id(anchor) if enemy_line == null else -1
	if cable.target >= 0:
		cable.local_hit = PlaneXZ.project(anchor) - targets.live.bodies[cable.target].point
	cable.mode = Mode.SIDE if side else Mode.SWING
	if not _route(cable, motion):
		return false
	cable.rest = cable.route.length
	if cable.target >= 0 and not side and not motion.at_rest():
		enemy_line = cable
	else:
		line = cable
	latched.emit()
	return true


func press(anchor: Vector3) -> void:
	if launching() or side_active():
		return
	if line == null:
		if not catch_at(anchor) or line == null:
			return
	if charging():
		line.loading = true
	elif motion.at_rest():
		line.loading = true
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
	line.loading = false


func launch() -> void:
	if not charging():
		return
	if line.tension >= minimum_load and preview().speed >= minimum_speed:
		_begin_pull(line)
		launched.emit()


func _begin_pull(cable: Cable) -> void:
	cable.heading = cable.route.inward.normalized().rotated(deg_to_rad(cable.offset_degrees))
	cable.mode = Mode.LAUNCH
	cable.elapsed = 0.0
	cable.rest = cable.route.length / (1.0 + strain_at_full_load * cable.tension)


func deployed_limit() -> float:
	return max_anchor_distance + (line.payout if line != null else 0.0)


func aim_enemy(angles: Vector2, manual := 0.0) -> void:
	if enemy_line != null:
		var steering := enemy_line.reeling and not charging() and not launching()
		enemy_line.look = angles if steering else Vector2.INF
		enemy_line.sideways = manual if steering else 0.0
	elif charging() and line.target >= 0:
		line.look = angles


## Slide the contact around the near face. Keep extension unchanged as the
## grip moves so looking up or down cannot pump the spring. The probe uses
## the same rule with the last known aim.
func _slide(cable: Cable, body: Glide, dt: float) -> void:
	if not cable.look.is_finite() or not cable.route.bends.is_empty():
		cable.sideways = 0.0
		return
	var pair := _pair(body)
	var target := pair.bodies[cable.target]
	var delta := target.point - body.point
	var forward := delta.normalized()
	var yaw := forward.angle_to(Vector2.RIGHT.rotated(-deg_to_rad(cable.look.y)))
	var radius := target.body_radius
	var distance := maxf(delta.length(), radius + 0.001)
	var rim := acos(radius / distance) * 0.96
	var turn := asin(clampf(sin(clampf(yaw, -PI / 2, PI / 2)) * distance / radius, -1, 1))
	var desired := -forward.rotated(-clampf(turn, -rim, rim)) * radius
	var old := cable.local_hit
	var amount := hook_slide_speed * dt
	if old.length() < radius - 0.001:
		cable.local_hit = old.move_toward(desired, amount)
	else:
		cable.local_hit = old.rotated(
			clampf(old.angle_to(desired), -amount / radius, amount / radius)
		)
	var h := height + tan(deg_to_rad(cable.look.x)) * (delta + desired).length()
	var y := move_toward(cable.anchor.y, clampf(h, 0.01, targets.target_height - 0.01), amount)
	var eye := PlaneXZ.world_at(body.point, height)
	var next := PlaneXZ.world_at(target.point + cable.local_hit, y)
	cable.rest = maxf(0.0, cable.rest + eye.distance_to(next) - eye.distance_to(cable.anchor))
	cable.anchor = next
	_route(cable, body)


func _route(cable: Cable, body: Glide, hop_step := false) -> bool:
	var previous := cable.route.length
	var eye := PlaneXZ.world_at(body.point, height)
	if cable.target >= 0:
		var attachment := _pair(body).bodies[cable.target].point + cable.local_hit
		cable.anchor = PlaneXZ.world_at(attachment, cable.anchor.y)
		cable.route.update_moving(cable.anchor, eye, body.field)
	else:
		cable.route.update(cable.anchor, eye, body.field)
	var change := cable.route.length - previous
	# Pay out only the swept hop's share of the routed path. Keep any existing
	# stretch and return the extra reach as soon as the path shortens.
	if hop_step and change > 0.0:
		cable.payout += change
		cable.rest += change
	elif change < 0.0:
		cable.payout = maxf(0.0, cable.payout + change)
	return cable.route.length <= max_anchor_distance + cable.payout


func _pay_out(cable: Cable, body: Glide) -> void:
	if cable == null:
		return
	_route(cable, body, true)
	if cable.mode != Mode.LAUNCH:
		cable.rest = minf(cable.rest, cable.route.length)


func _free_step(body: Glide, delta: float) -> void:
	var remaining := delta
	while body.hopping() and remaining > 0.0000001:
		var dt := minf(remaining, STEP)
		remaining -= dt
		var before := body.point
		body.step_hop(dt)
		body.step(dt)
		_pair(body).step(body, before, player_mass_kg, dt)
	if remaining > 0.0000001:
		var before := body.point
		body.step(remaining)
		_pair(body).step(body, before, player_mass_kg, remaining)


func _glide_end(body: Glide) -> Vector2:
	while body.hopping() and not _hit.is_finite():
		_free_step(body, STEP)
	return _hit if _hit.is_finite() else _pair(body).coast_end(body)


func release_target() -> Vector2:
	if not motion.hopping():
		return targets.live.coast_end(motion)
	_prepare_probe()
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
	if line != null and not _route(line, motion):
		cut()
	if enemy_line != null and not _route(enemy_line, motion):
		drop_enemy()
	if charging():
		_slide(line, motion, delta)
		var before := motion.point
		if motion.hopping():
			motion.step_hop(delta)
			_pay_out(line, motion)
			_pay_out(enemy_line, motion)
		targets.live.step(motion, before, player_mass_kg, delta, true)
		if enemy_line != null and not _route(enemy_line, motion):
			drop_enemy()
		if not _route(line, motion):
			cut()
			return
		motion.advance_clock(delta)
		_adjust_heading(delta, lean)
		var full := line.elapsed >= full_load_seconds
		var rate := 1.0 if line.loading else -full_load_seconds / unload_seconds
		line.elapsed = clampf(line.elapsed + delta * rate, 0.0, full_load_seconds)
		var amount := line.elapsed / full_load_seconds
		line.tension = amount * (1.0 + load_resistance * (1.0 - amount))
		if not full and amount >= 1.0:
			loaded.emit()
		return
	var remaining := delta
	while remaining > 0.0000001:
		if line == null and enemy_line == null:
			_free_step(motion, remaining)
			return
		var dt := minf(remaining, STEP)
		remaining -= dt
		var cuts := _tick(line, enemy_line, motion, dt)
		if cuts & CUT_MOVE:
			cut()
		if cuts & CUT_ENEMY:
			drop_enemy()


# Apply both pulls before stepping the skater, the hop and the enemy pair once.
func _tick(cable: Cable, tow: Cable, body: Glide, dt: float) -> int:
	var before := body.point
	if body.hopping():
		body.step_hop(dt)
		_pay_out(cable, body)
		_pay_out(tow, body)
	var powered := cable != null and cable.mode == Mode.LAUNCH
	var cuts := 0
	if powered:
		if not _pull(cable, body, dt):
			cuts |= CUT_MOVE
	else:
		if cable != null and (not body.at_rest() or cable.target >= 0):
			_swing(cable, body, dt)
		if tow != null:
			_slide(tow, body, dt)
			_swing(tow, body, dt)
		body.step(dt)
	var hit := _pair(body).step(body, before, player_mass_kg, dt)
	if cable != null:
		if (powered and hit) or not _finish_route(cable, body):
			cuts |= CUT_MOVE
	if tow != null and not _finish_route(tow, body):
		cuts |= CUT_ENEMY
	return cuts


func _finish_route(cable: Cable, body: Glide) -> bool:
	var valid := _route(cable, body)
	if cable.mode != Mode.LAUNCH:
		cable.rest = minf(cable.rest, cable.route.length)
	return valid


func _swing(cable: Cable, body: Glide, dt: float) -> void:
	var route := cable.route
	var inward := route.inward
	# Passive take-up has no force. An active winch engages on this very tick.
	if cable.rest > route.length:
		cable.rest = route.length
		if not cable.reeling:
			cable.tension = 0.0
			cable.tow_time = 0.0
			return
	var winching := false
	if cable.reeling:
		var radius := minimum_radius
		if cable.target >= 0 and cable.mode == Mode.SWING and cable.tow_time >= tow_delay:
			radius = maxf(radius, side_clearance - _pair(body).bodies[cable.target].body_radius)
		var minimum := Vector2(route.fixed_span + radius, cable.anchor.y - height).length()
		winching = route.length > minimum and reel_speed > 0.0
		var power := clampf((reel_stall_load - cable.tension) / 0.35, 0.0, 1.0)
		cable.rest = minf(cable.rest, maxf(minimum, cable.rest - reel_speed * power * dt))
	# With a moving anchor, use relative radial speed and the two-body
	# reduced mass. Each end feels the same force along its own tangent.
	var effective_mass := player_mass_kg
	var closing := body.velocity.dot(inward)
	var pair := _pair(body)
	var outward := route.at_anchor(cable.anchor)
	if cable.target >= 0:
		var kg := pair.masses[cable.target]
		effective_mass = kg * player_mass_kg / (kg + player_mass_kg)
		closing += pair.bodies[cable.target].velocity.dot(outward)
	var stiffness := full_tension_n / (swing_strain * maxf(cable.rest, 1.0))
	stiffness = minf(stiffness, effective_mass * 10000.0)
	var damping := 2.0 * damping_ratio * sqrt(stiffness * effective_mass)
	var force := stiffness * (route.length - cable.rest) - damping * closing
	force = maxf(force, effective_mass * reel_acceleration if winching else 0.0)
	if cable.target >= 0:
		var target := pair.bodies[cable.target]
		target.velocity += outward * (force * dt / pair.masses[cable.target])
		if route.bends.is_empty() and cable.mode == Mode.SWING:
			_handle_enemy(cable, body, target, effective_mass, force, dt)
		else:
			cable.tow_time = 0.0
	cable.tension = force / full_tension_n
	var tangent := inward.normalized().orthogonal()
	var speed := body.velocity.length()
	var alignment := body.velocity.dot(tangent) / maxf(speed, 1.0)
	var weight := minf(1.0, force / (player_mass_kg * 8.0))
	if cable.target >= 0:
		weight *= 1.0 - smoothstep(tow_delay, tow_delay + tow_ramp, cable.tow_time)
	var assist := tangent * alignment * weight * inward.length() * arc_push
	body.velocity += (inward * force / player_mass_kg + assist) * dt


## Active cable motors share momentum. The forward motor cancels lag, while
## braking sideways drift keeps the enemy on the caught side. Manual sweeps override matching.
func _handle_enemy(
	cable: Cable, body: Glide, target: Glide, kg: float, force: float, dt: float
) -> void:
	var mass := _pair(body).masses[cable.target]
	var shared := (
		(body.velocity * player_mass_kg + target.velocity * mass) / (player_mass_kg + mass)
	)
	var forward := shared.normalized()
	var separation := target.point - body.point
	if cable.flank == 0:
		cable.flank = 1.0 if forward.cross(separation) >= 0 else -1.0
	var steer := cable.sideways
	var correction := Vector2.ZERO
	if force > 0.0 or cable.tow_time >= tow_delay:
		cable.tow_time += dt * cable.clock_ratio
	else:
		cable.tow_time = maxf(0.0, cable.tow_time - dt)
	var blend := smoothstep(tow_delay, tow_delay + tow_ramp, cable.tow_time)
	if blend > 0 and shared.length() > minimum_speed:
		var side := -forward.orthogonal() * cable.flank
		var lag := -separation.dot(forward)
		var spread := separation.dot(side)
		var closing := body.velocity - target.velocity
		var spacing := maxf(0.0, side_clearance - spread)
		var along := clampf(lag * catch_up_rate, -shared.length() * 0.6, shared.length() * 0.6)
		var across := spacing * catch_up_rate
		if cable.reeling and spread > side_clearance:
			across = -minf(reel_speed, (spread - side_clearance) * catch_up_rate)
		var desired := forward * along + side * across
		correction = ((desired + closing) * match_rate).limit_length(tow_acceleration)
		correction *= blend * (1.0 - absf(steer))
	if force > 0 or blend > 0:
		var right := -cable.route.inward.normalized().orthogonal()
		var power := minf(
			steer_acceleration, force / kg * steering_strength + steer_acceleration * blend
		)
		correction += right * steer * power
	var impulse := correction * (kg * dt)
	target.velocity += impulse / mass
	body.velocity -= impulse / player_mass_kg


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
	var initial_force := cable.tension * full_tension_n
	var reaction := cable.route.at_anchor(cable.anchor)
	var travel := (body.velocity + acceleration * (0.5 * dt)) * dt
	var hit := body._contact(body.point, travel.normalized(), travel.length())
	var fraction := clampf(hit.x / maxf(travel.length(), 0.000000001), 0.0, 1.0)
	body.point = (body.point + travel * fraction).clamp(body.bounds.position, body.bounds.end)
	var in_range := _route(cable, body)
	body.velocity += (acceleration + _acceleration(cable)) * (0.5 * dt * fraction)
	if cable.target >= 0:
		var pair := _pair(body)
		var mean_force := 0.5 * (initial_force + cable.tension * full_tension_n)
		pair.bodies[cable.target].velocity += (
			reaction * (mean_force * dt * fraction / pair.masses[cable.target])
		)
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
	if line == null and enemy_line == null:
		return {"points": points, "speed": motion.velocity.length()}
	var cable := line.copy() if line != null else null
	var tow := enemy_line.copy() if enemy_line != null else null
	_prepare_probe()
	if cable != null:
		_route(cable, _probe)
	if tow != null:
		_route(tow, _probe)
	if charging():
		_begin_pull(cable)
	var powered := cable != null and cable.mode == Mode.LAUNCH
	var ticks := ceili((2.0 if powered else preview_seconds) / STEP)
	for i in ticks:
		var cuts := _tick(cable, tow, _probe, STEP)
		if cuts & CUT_MOVE:
			cable = null
		if cuts & CUT_ENEMY:
			tow = null
		if _hit.is_finite():
			points.append(_hit)
			break
		if (
			(cable == null and (powered or tow == null))
			or (_probe.at_rest() and not _probe.hopping())
		):
			points.append(_probe.point)
			break
		if (i + 1) % SAMPLE_TICKS == 0:
			points.append(_probe.point)
	if powered and not _hit.is_finite():
		points.append(_glide_end(_probe))
	return {"points": points, "speed": _probe.velocity.length()}
