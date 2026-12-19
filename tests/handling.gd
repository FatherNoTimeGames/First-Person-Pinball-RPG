extends SceneTree
## Integration checks use real input time and the production scene.
const DT := 1.0 / 120.0
var lab
var rig
var player
var a
var b
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL  ", what)


func _run() -> void:
	lab = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(lab)
	lab.set_physics_process(false)
	rig = lab.sling
	player = lab.glide
	a = lab.targets.live.bodies[0]
	b = lab.targets.live.bodies[1]
	_locks()
	_time()
	_view()
	_tow()
	_throw()
	print("Handling  |  %d checks  |  %d failures" % [checks, failures])
	await create_timer(0.7).timeout
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func _aim(yaw: float, pitch := 0.0) -> Vector3:
	lab.controls.angles = Vector2(pitch, yaw)
	lab._place_view()
	return lab.aim_point()


func _locks() -> void:
	lab.reset_room()
	var point := _aim(17.1)
	_check(lab.lock.enemy == 0, "enemy assist extends beyond static margin")
	a.point.y += 0.1
	_check(absf(_aim(16.6).x - point.x - 0.1) < 0.001, "lock follows local contact")
	_check(not _aim(19).is_finite() and lab.lock.enemy < 0, "leave cone")
	_aim(-17.1)
	_check(lab.lock.enemy == 1, "heavy lock")
	rig.max_anchor_distance = 15
	_check(not _aim(-17.1).is_finite() and not lab.lock.point.is_finite(), "range break")
	rig.max_anchor_distance = 56
	var floor_hit := _aim(-8, -rad_to_deg(atan2(lab.eye_height, 12)))
	_check(absf(floor_hit.y) < 0.001 and lab.lock.enemy < 0, "can pick closer floor")
	_aim(-24.6)
	_check(lab.lock.enemy < 0 and lab.lock.point.is_finite(), "bumper lock")
	_check(not _aim(-40.2).is_finite(), "tighter bumper cone")
	_aim(12)
	a.point = Vector2(34, -13)
	player.point = Vector2(10, -13)
	_aim(0)
	_check(lab.lock.enemy == -1, "nearer bumper blocks a retained lock")


func _time() -> void:
	var pace = lab.pace
	for speed in [12, 45]:
		lab.reset_room()
		player.velocity = Vector2(speed, 0)
		lab.controls._look(Vector2(1, 0))
		lab._physics_process(DT)
		_check(absf(lab.controls.angles.y + 1) < 0.001, "world scale independent of look")
		_check(absf(player._clock - DT * 1.0) < 0.00001, "no ambient slowdown")
		_check(lab.pace.peak > speed - 0.1, "HUD speed in simulated m/s")


func _view() -> void:
	lab.reset_room()
	player.velocity = Vector2(45, 0)
	for i in 180:
		lab.controls._look(Vector2(1.2, 0))
		lab.look.step(lab.controls, rig, DT)
	var edge: float = absf(lab.controls.angles.y)
	_check(absf(edge - 144.0) < 0.01, "unrestricted yaw past 180")
	lab.look.step(lab.controls, rig, DT)
	_check(is_equal_approx(absf(lab.controls.angles.y), edge), "no free glide pull")
	for sign_value in [-1, 1]:
		lab.reset_room()
		player.point = Vector2(60, 0)
		player.velocity = Vector2(-15, 0)
		a.point = Vector2(75, 0)
		_aim(0)
		lab._trigger(true)
		lab._reel_enemy(true)
		var previous := 0.0
		var fastest := 0.0
		for i in 32:
			lab.controls._look(Vector2(5 * sign_value, 0))
			lab._physics_process(DT)
			fastest = maxf(fastest, absf(lab.controls.angles.y - previous) / DT)
			previous = lab.controls.angles.y
		_check(fastest <= lab.look.enemy_rate + 0.01 and fastest > 0, "enemy look speed cap")
		_check(rig.enemy_line.local_hit.y * sign_value > 0.2, "hook slides across rim")
		_check(a.velocity.y * sign_value > 0.1, "look steers enemy both ways")
		var released: Vector2 = a.velocity
		rig.drop_enemy()
		_check(released == a.velocity, "cut carries aimed velocity")


func _tow() -> void:
	var pace = lab.pace
	for side in [-1, 1]:
		for reel in [false, true]:
			lab.reset_room()
			player.point = Vector2(50, 36 * side)
			player.velocity = Vector2(45, 0)
			a.point = Vector2(50, 51 * side)
			_aim(-90 * side)
			lab._trigger(true)
			lab._reel_enemy(reel)
			_check(
				is_equal_approx(pace.scale, pace.catch_scale) and pace.flash == 1,
				"fast catch pulse"
			)
			for i in 240:
				lab._physics_process(DT)
				if i == 24:
					_check(rig.enemy_line.tow_time < rig.tow_delay, "initial swing before tow")
					_check(rig.enemy_line.sideways == 0, "view recenter cannot steer")
				if i == 70:
					_check(pace.scale > pace.catch_scale and pace.scale < 1, "eased recovery")
			_check(pace.scale == 1 and rig.enemy_line != null, "full speed while attached")
			var d: Vector2 = a.point - player.point
			var f: Vector2 = player.velocity.normalized()
			_check(absf(d.dot(f)) < 1.5 and f.cross(d) * side > 3, "on caught flank")
			_check(absf((a.velocity - player.velocity).dot(f)) < 2, "matched forward speed")
			var yaw := Vector2.RIGHT.rotated(-deg_to_rad(lab.controls.angles.y))
			_check(absf(yaw.angle_to(d)) < deg_to_rad(40), "in view at neutral")
			var v: Vector2 = a.velocity
			rig.drop_enemy()
			_check(a.velocity == v and pace.scale == 1, "release without impulse")
	for speed in [9.99, 10.0, 10.01, 20.0]:
		lab.reset_room()
		player.velocity = Vector2(speed, 0)
		_aim(12)
		lab._trigger(true)
		var expected: float = 1.0 if speed < 10.0 else pace.catch_scale
		_check(
			rig.enemy_line.target == 0 and is_equal_approx(pace.scale, expected),
			"catch at %.2f m/s" % speed
		)
	lab.reset_room()
	player.velocity = Vector2(45, 0)
	_aim(-32)
	lab._trigger(true)
	_check(rig.line.target == -1 and pace.scale == 1, "fixed catch stays at speed")


func _throw() -> void:
	lab.reset_room()
	player.point = Vector2(60, 0)
	player.velocity = Vector2(0, -5)
	a.point = Vector2(75, 0)
	b.point = Vector2(85, 0)
	a.velocity = Vector2(16, 0)
	_aim(0)
	lab._trigger(true)
	var pace = lab.pace
	_check(pace.aligned and pace.scale == pace.throw_scale, "aligned even below threshold")
	b.velocity = Vector2(0, 20)
	pace.refresh(rig)
	_check(not pace.aligned and pace.scale == 1, "escaping target clears cue")
	b.velocity = Vector2.ZERO
	a.velocity = Vector2(-16, 0)
	pace.refresh(rig)
	_check(not pace.aligned, "receding throw")
	a.point = Vector2(19, 13)
	b.point = Vector2(30, 13)
	a.velocity = Vector2(16, 0)
	pace.refresh(rig)
	_check(not pace.aligned, "bumper blocks predicted throw")
	a.point = Vector2(75, 0)
	b.point = Vector2(85, 0)
	pace.refresh(rig)
	rig.drop_enemy()
	_check(not pace.aligned and pace.scale == 1, "cut exits slowdown")
	for i in 95:
		lab._physics_process(DT)
	_check(b.velocity.x > 0, "predicted throw actually hits")
