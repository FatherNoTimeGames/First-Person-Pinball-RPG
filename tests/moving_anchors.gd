extends SceneTree
## Compare both masses on the same approach and exercise the actual scene wiring.
const LAB = preload("res://single_grapple/single_grapple.tscn")
const Route = preload("res://player/cable_route.gd")
const PlaneXZ = preload("res://player/floor_plane.gd")
const DT = 1.0 / 120.0
var lab
var g
var rig
var pair
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL  ", message)


func _run() -> void:
	lab = LAB.instantiate()
	root.add_child(lab)
	lab.set_physics_process(false)
	g = lab.glide
	rig = lab.sling
	pair = lab.targets.live
	_sight_lines()
	_launch()
	# Compare the original half-second of simulation independently of the catch effect.
	var scale: float = lab.pace.catch_scale
	lab.pace.catch_scale = 1.0
	_compare()
	lab.pace.catch_scale = scale
	_contact()
	_routing()
	_limits()
	print("Moving anchors  |  %d checks  |  %d failures" % [checks, failures])
	await create_timer(0.6).timeout
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func _reset() -> void:
	lab.controls._clear()
	lab.reset_room()


func _step(count: int) -> void:
	for i in count:
		lab._physics_process(DT)


func _aim(point: Vector2) -> void:
	lab.controls.angles = Vector2(0, -rad_to_deg((point - g.point).angle()))
	lab._place_view()


func _sight_lines() -> void:
	_reset()
	_check(
		pair.masses.x < rig.player_mass_kg and pair.masses.y > rig.player_mass_kg,
		"masses straddle player"
	)
	var left: Vector2 = pair.bodies[0].point
	var right: Vector2 = pair.bodies[1].point
	for i in 2:
		var target = pair.bodies[i]
		_aim(target.point)
		var hit: Vector3 = lab.aim_point()
		_check(pair.surface_id(hit) == i, "opening shot can hit each target")
		_check(
			absf(PlaneXZ.project(hit).distance_to(target.point) - target.body_radius) < 0.001,
			"hit is on rim"
		)
		_check(
			PlaneXZ.project(lab.targets.models[i].position).is_equal_approx(target.point),
			"render and collider agree"
		)
		_aim(Vector2(24, signf(target.point.y) * 13))
		_check(
			lab.aim_point().is_finite() and pair.surface_id(lab.aim_point()) == -1,
			"red opening clear"
		)
	lab.targets.swap_sides = true
	_reset()
	_check(pair.bodies[0].point == right and pair.bodies[1].point == left, "swap starting sides")
	lab.targets.swap_sides = false
	_reset()
	g.point = Vector2(10, 13)
	pair.bodies[0].point = Vector2(34, 13)
	_aim(pair.bodies[0].point)
	_check(
		pair.surface_id(lab.aim_point()) == -1 and absf(lab.aim_point().z + 21.5) < 0.001,
		"no grappling through a bumper"
	)
	g.point = Vector2(110, 0)
	pair.bodies[0].point = Vector2(169, 0)
	_aim(pair.bodies[0].point)
	_check(not lab.aim_point().is_finite(), "moving anchor acquisition has normal reach")
	pair.bodies[0].point = Vector2(120, 0)
	pair.bodies[1].point = Vector2(125, 0)
	_check(pair.surface_id(lab.aim_point()) == 0, "nearer target wins")
	lab.controls.angles.x = -45
	lab._place_view()
	_check(absf(lab.aim_point().y) < 0.001, "floor before target blocks low shots")


func _launch() -> void:
	var speed := Vector2.ZERO
	for i in 2:
		_reset()
		var b = pair.bodies[i]
		var origin: Vector2 = b.point
		_aim(origin)
		lab.controls._edge(true, &"joy_0_5")
		_step(205)
		var guide: Dictionary = rig.preview()
		_check(
			rig.line.target == i and b.point == origin and b.at_rest(),
			"windup and preview leave target still"
		)
		lab.controls.launch_requested.emit()
		_check(rig.launching(), "launch from moving anchor")
		for j in 240:
			if not rig.launching():
				break
			_step(1)
		speed[i] = g.velocity.length()
		_check(absf(guide.speed - speed[i]) < 0.04, "predicted launch speed")
		_check(rig.release_target().distance_to(guide.points[-1]) < 0.05, "predicted contact")
		_check(
			b.velocity.dot(g.velocity) < 0 and b.point.distance_to(origin) > 0, "reaction at anchor"
		)
		for j in 400:
			if g.point.distance_to(b.point) <= 1.46:
				break
			_step(1)
		_check(
			g.point.distance_to(guide.points[-1]) < 0.16,
			"actual first contact matches launch guide"
		)
	_check(speed.y > speed.x * 1.7, "heavy target is a better launch anchor")


func _crossing(i: int, reel: bool) -> void:
	_reset()
	g.point = Vector2(92, 0)
	g.velocity = Vector2(20, 0)
	pair.bodies[i].point = Vector2(92, 20)
	_aim(pair.bodies[i].point)
	lab._trigger(true)
	lab._reel_enemy(reel)


func _compare() -> void:
	var turn := Vector2.ZERO
	var drift := Vector2.ZERO
	for i in 2:
		_crossing(i, false)
		var target = pair.bodies[i]
		var start: Vector2 = target.point
		var contact: Vector2 = PlaneXZ.project(rig.enemy_line.anchor) - target.point
		var preview: Dictionary = rig.preview()
		_check(target.point == start and target.at_rest(), "preview never pushes the live enemy")
		_step(4)
		_check(g.point.distance_to(preview.points[1]) < 0.001, "trajectory matches swing")
		_step(56)
		turn[i] = rad_to_deg(g.velocity.angle())
		drift[i] = start.distance_to(target.point)
		_check(
			(
				(
					(PlaneXZ.project(rig.enemy_line.anchor) - target.point).distance_to(
						rig.enemy_line.local_hit
					)
					< 0.001
				)
				and absf(rig.enemy_line.local_hit.length() - contact.length()) < 0.001
			),
			"sliding hit follows the target rim"
		)
		_check(
			PlaneXZ.project(lab.targets.models[i].position).distance_to(target.point) < 0.001,
			"render follows target"
		)
		var distance: float = target.point.distance_to(g.point)
		var old: Vector2 = g.velocity
		var towed: Vector2 = target.velocity
		rig.drop_enemy()
		_check(g.velocity == old and target.velocity == towed, "cut preserves both velocities")
		_step(12)
		_check(target.point.distance_to(start) > drift[i], "coasting after cut")
		_crossing(i, true)
		_step(60)
		_check(target.point.distance_to(g.point) < distance - 1, "reeling closes relative distance")
		lab._reel_enemy(false)
		_check(
			rig.enemy_line.target == i and not rig.enemy_line.reeling,
			"release pauses winch on target"
		)
		_aim(Vector2(0, 0))
		lab._reel_enemy(true)
		_check(rig.enemy_line.target == i and rig.enemy_line.reeling, "resume without retargeting")
		_reset()
		g.point = Vector2(60, 0)
		g.velocity = Vector2(20, 0)
		target.point = Vector2(45, 0)
		_aim(target.point)
		lab._trigger(true)
		lab._reel_enemy(true)
		_step(60)
		_check(target.velocity.x > 0 and target.point.x > 45, "enemy towed forward")
		if i == 0:
			_check(g.velocity.x > 12 and target.point.x > 54, "light tow keeps skating")
		else:
			_check(g.velocity.x < 0, "heavy catch turns the player back")
	print(
		(
			"Matched 0.50 s crossing  |  light %.1f degrees, %.2f m  |  heavy %.1f degrees, %.2f m"
			% [turn.x, drift.x, turn.y, drift.y]
		)
	)
	_check(turn.y > 3 * turn.x and turn.x > 0, "heavy carve changes heading more")
	_check(drift.x > 3 * drift.y, "light target moves more")
	_crossing(0, false)
	g.velocity = Vector2(0, 15)
	_step(10)
	_check(
		pair.bodies[0].at_rest() and is_zero_approx(rig.enemy_line.tension),
		"no push from closing slack line"
	)
	lab._reel_enemy(true)
	_step(1)
	_check(pair.bodies[0].velocity.y < 0, "immediate reel takes up slack")
	_crossing(0, false)
	g.velocity = Vector2(0, -15)
	rig.enemy_line.rest += 2
	rig._swing(rig.enemy_line, g, rig.STEP)
	_check(
		pair.bodies[0].at_rest() and g.velocity == Vector2(0, -15), "slack cannot pull either body"
	)
	var before: Vector2 = g.velocity * rig.player_mass_kg
	rig._swing(rig.enemy_line, g, rig.STEP)
	var after: Vector2 = g.velocity * rig.player_mass_kg + pair.bodies[0].velocity * pair.masses[0]
	_check(before.distance_to(after) < 0.001, "equal opposite radial impulses")


func _contact() -> void:
	for i in 2:
		_reset()
		var target = pair.bodies[i]
		g.point = Vector2(60, 0)
		g.velocity = Vector2(25, 0)
		target.point = Vector2(63, 0)
		var end: Vector2 = rig.release_target()
		_check(absf(end.x - 61.55) < 0.001, "free forecast sees body")
		_step(9)
		_check(
			target.velocity.x > 0 and g.point.distance_to(target.point) > 1.44,
			"harmless impact separates both"
		)
		_check((g.velocity.x > 0) == (i == 0), "light yields and heavy rebounds")
		_reset()
		g.point = Vector2(80, 0)
		g.velocity = Vector2(1000, 0)  # Sweeps more than 8 m in one tick.
		target.point = Vector2(84, 0)
		_step(1)
		_check(
			g.point.x < target.point.x and target.velocity.x > 0,
			"high speed sweep cannot skip enemy"
		)
		_reset()
		target.point = Vector2(40, 0)
		target.velocity = Vector2(0, 2)
		g.point = Vector2(44, 0)
		_aim(target.point)
		lab._trigger(true)
		_step(8)
		_check(
			(
				rig.line.target == i
				and target.point.y > 0
				and (
					absf(
						(
							PlaneXZ.project(rig.line.anchor).distance_to(target.point)
							- target.body_radius
						)
					)
					< 0.001
				)
			),
			"reticle follows moving surface during charge"
		)
	_reset()
	var a = pair.bodies[0]
	var b = pair.bodies[1]
	a.point = Vector2(70, 0)
	b.point = Vector2(74, 0)
	a.velocity = Vector2(25, 0)
	_step(14)
	_check(b.velocity.x > 0 and a.velocity.x < 0, "two passive enemies exchange momentum")
	a.point = Vector2(24, 8)
	a.velocity = Vector2(0, 20)
	_step(12)
	_check(a.velocity.y < -25, "enemy rebounds from red bumper")
	_reset()
	_check(
		(
			a.at_rest()
			and b.at_rest()
			and a.point == lab.targets.left_start
			and b.point == lab.targets.right_start
		),
		"room restart restores both targets"
	)


func _routing() -> void:
	_reset()
	var route := Route.new()
	var eye := Vector3(13, 1.65, -34)
	var anchor := Vector3(13, 1.65, -14)
	route.update_moving(anchor, eye, g.field)
	_check(route.bends.size() == 1, "wrapped enemy cable")
	var length := route.length
	for j in range(1, 121):
		anchor.x -= 0.1
		route.update_moving(anchor, eye, g.field)
		if absf(route.length - length) > 0.102:
			_check(false, "enemy-end tangent is continuous")
			break
		length = route.length
	_check(route.bends.is_empty(), "enemy movement unwinds a post")
	_reset()
	var target = pair.bodies[0]
	g.point = Vector2(34, 13)
	g.velocity = Vector2(2, 0)
	target.point = Vector2(14, 13)
	rig.catch_at(Vector3(13, 1.65, -15))
	rig.enemy_line.reeling = true
	var preview: Dictionary = rig.preview()
	_step(4)
	_check(
		rig.enemy_line.route.bends.size() == 1 and target.velocity.length() > 0,
		"routed cable moves target"
	)
	_check(preview.points[1].distance_to(g.point) < 0.001, "moving wrap preview matches live")
	_check(
		absf(rig.enemy_line.route.at_anchor(rig.enemy_line.anchor).y) > 0.1,
		"target pulls toward first tangent"
	)


func _limits() -> void:
	_reset()
	var target = pair.bodies[0]
	g.point = Vector2(70, 0)
	g.velocity = Vector2(1, 0)
	target.point = Vector2(125, 0)
	_aim(target.point)
	lab._trigger(true)
	lab._trigger(false)
	_check(rig.enemy_line.target == 0, "near-limit catch")
	target.point.x += 3
	var old: Vector2 = g.velocity
	rig.advance(0, 0)
	_check(rig.enemy_line == null and old == g.velocity, "out-of-range target cuts cleanly")
	_crossing(1, false)
	lab._hop(Vector2.LEFT)
	_step(8)
	_check(
		g.hopping() and rig.enemy_line.target == 1 and rig.enemy_line.payout > 0,
		"hop pays out on a moving anchor"
	)
	_reset()
	g.point = Vector2(21.65, 0)
	g.velocity = Vector2(10, 0)
	lab.corrections.pull(-1, true)
	_step(18)
	_check(rig.side_active() and rig.line.target == 0, "side pull catches enemy along its ray")
	lab.corrections.pull(-1, false)
	_check(rig.line == null, "side pull releases")
