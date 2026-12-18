extends SceneTree
## Phase 2.1 reference arena with the current release and cable rules.
const LAB := preload("res://room/launch_lab.tscn")
const FloorPlane = preload("res://player/floor_plane.gd")
const DT := 1.0 / 120.0
var lab
var checks := 0
var failures := 0
var contact := Vector2.INF
var after := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL  ", description)


func _record() -> void:
	if not contact.is_finite():
		contact = lab.glide.point
		after = lab.glide.velocity


func _run() -> void:
	lab = LAB.instantiate()
	lab.get_node("Chamber").dimensions = Vector3(60, 18, 108)
	lab.get_node("Slingshot").full_load_seconds = 1.0
	root.add_child(lab)
	lab.set_physics_process(false)
	lab.glide.bounced.connect(_record)
	_surfaces()
	_glide()
	_impacts()
	_launches()
	_turns()
	_random_runs()
	print("Phase 2.1  |  %d checks  |  %d failures" % [checks, failures])
	await create_timer(0.55).timeout
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func _start(point: Vector2, velocity: Vector2) -> void:
	lab.reset_room()
	contact = Vector2.INF
	lab.glide.point = point
	lab.glide.velocity = velocity
	lab._place_view()


func _aim(point: Vector2, pitch := 0.0) -> void:
	var to: Vector2 = point - lab.glide.point
	lab.controls.angles = Vector2(pitch, -rad_to_deg(to.angle()))
	lab._place_view()


func _trigger(index: int, down: bool) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = 4 + index
	e.axis_value = 1.0 if down else 0.0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tap(index: int) -> void:
	_trigger(index, true)
	_trigger(index, false)


func _advance(ticks: int) -> void:
	for i in ticks:
		lab._physics_process(DT)


func _surfaces() -> void:
	var room = lab.chamber
	var field = room.field
	_check(room.dimensions == Vector3(60, 18, 108), "enlarged floor")
	_check(field.centers.size() == 8 and lab.glide.field == field, "shared eight bumpers")
	for center in field.centers:
		_start(center - Vector2(6, 0), Vector2.ZERO)
		_aim(center)
		var anchor := FloorPlane.project(lab.aim_point())
		_check(anchor.distance_to(center - Vector2(field.radius, 0)) < 0.001, "front face")
		_aim(center, 35.0)
		_check(lab.aim_point().y > field.height, "aim above bumper")
		_aim(center, -35.0)
		_check(absf(lab.aim_point().y) < 0.001, "aim at floor in front")
	var eye := Vector3(13, 5, -20)
	var top := Vector3(13, field.height, -24)
	_check(room.hit(eye, eye.direction_to(top)).distance_to(top) < 0.001, "low bumper cap")
	lab.glide.reset(108, 60, Vector2(24, 13), field)
	_check(lab.glide.point.distance_to(Vector2(24, 13)) > field.radius, "safe edited start")


func _glide() -> void:
	var g = lab.glide
	var loss := 0.0
	for speed in [5.0, 12.0, 24.0, 32.0]:
		_start(lab.start, Vector2(speed, 0))
		g.step(1.0)
		var next: float = speed - g.velocity.x
		_check(next > loss and next < 3.21, "lighter deceleration as speed falls")
		loss = next
	_start(lab.start, Vector2(25, 0))
	var predicted: Vector2 = lab.forecast()
	var ticks := 0
	while not g.at_rest() and ticks < 1500:
		g.step(DT)
		ticks += 1
	var coast: float = g.point.distance_to(lab.start)
	print("25 m/s glide  %.2f m in %.2f s" % [coast, ticks * DT])
	_check(g.at_rest() and lab.impacts == 0 and absf(coast - 104.34) < 0.02, "open lane")
	_check(predicted.distance_to(g.point) < 0.01, "stop matches laser")
	g.step(5.0)
	_check(g.at_rest(), "no residual creep")


func _impacts() -> void:
	var g = lab.glide
	_start(Vector2(12, 13), Vector2(70, 0))
	var hit: Vector2 = lab.forecast()
	g.step(0.25)
	_check(hit.distance_to(Vector2(21.05, 13)) < 0.001, "laser includes player radius")
	_check(contact.distance_to(hit) < 0.001 and g.velocity.x < 0.0, "high speed sweep")
	var expected: float = sqrt(70.0 * 70.0 - 2.0 * g.drag * 9.05) * g.rebound_retention
	_check(absf(after.length() - expected) < 0.001, "ordinary retention, no extra kick")
	_start(Vector2(12, 11), Vector2(26, 0))
	hit = lab.forecast()
	g.step(0.6)
	var normal := (hit - Vector2(24, 13)).normalized()
	_check(contact.distance_to(hit) < 0.001, "oblique contact")
	_check(after.normalized().distance_to(Vector2.RIGHT.bounce(normal)) < 0.001, "round normal")
	_start(Vector2(12, 13), Vector2(25, 0))
	_aim(Vector2(24, 13))
	_tap(1)
	var arc: PackedVector2Array = lab.swing.forecast(g, lab.sling)
	_advance(60)
	_check(contact.distance_to(arc[-1]) < 0.001 and lab.sling.swinging(), "attached prediction")


func _brace(a: Vector2, b: Vector2, pitch := 0.0) -> void:
	_aim(a, pitch)
	_tap(0)
	_aim(b, pitch)
	_tap(1)
	_trigger(0, true)
	_trigger(1, true)
	_advance(156)


func _release() -> void:
	_trigger(0, false)
	_trigger(1, false)


func _launches() -> void:
	for side in [-1, 1]:
		_start(lab.start, Vector2.ZERO)
		_brace(Vector2(15, side * 30), Vector2(33, -side * 30))
		var hit: Vector2 = lab.forecast()
		_release()
		_advance(650)
		_check(contact.distance_to(hit) < 0.002, "03 and 06 forecast")
		# With wrapping the 03/06 shot bends during the pull and hits the inner pair.
		_check(lab.glide.at_bumper(contact) and contact.y * side > 7, "wrapped launch")
		_start(lab.start, Vector2.ZERO)
		_brace(Vector2(27, side * 30), Vector2(69, -side * 30))
		hit = lab.forecast()
		_release()
		_advance(650)
		_check(
			(
				contact.distance_to(hit) < 0.002
				and absf(contact.x - 107.55) < 0.01
				and contact.y * side > 7
			),
			"clear mirrored opening"
		)
	# A pair aimed over a nearby bumper pulls the body into its side before release.
	_start(Vector2(19, 13), Vector2.ZERO)
	_brace(Vector2(60, 13), Vector2(60, 13), 40.0)
	var target: Vector2 = lab.forecast()
	_check(lab.glide.at_bumper(target), "pull previews bumper")
	_release()
	_check(lab.pull != null and lab.pull.positions[-1].distance_to(target) < 0.001, "pull clips")
	_advance(60)
	_check(contact.distance_to(target) < 0.001 and after.x < 0.0, "pull hands off rebound")


func _turns() -> void:
	var wide := Vector2.ZERO
	for reel in [false, true]:
		_start(lab.start, Vector2.ZERO)
		_brace(Vector2(24, -13), Vector2(24, 13))
		_check(absf(lab.sling.prediction().length() - 23.11) < 0.05, "bumper pair launch speed")
		_release()
		_advance(120)
		_aim(Vector2(24, 13))
		_tap(1)
		if reel:
			_trigger(1, true)
		var arc: PackedVector2Array
		_advance(36)
		arc = lab.swing.forecast(lab.glide, lab.sling)
		_advance(24)
		_check(lab.glide.point.distance_to(arc[6]) < 0.002, "moving preview includes taper")
		var v: Vector2 = lab.glide.velocity
		print(
			(
				"Reel %s  catch %.2f  exit %.2f  turn %.1f°"
				% [reel, lab.catch_speed, v.length(), rad_to_deg(v.angle())]
			)
		)
		if reel:
			_trigger(1, false)
			_check(v.angle() > wide.angle() and v.length() > wide.length(), "tighter carve")
		else:
			wide = v
			_check(wide.y > 0 and wide.length() > lab.catch_speed, "wide carve gains speed")
		lab._retract(1)
		_check(lab.glide.velocity == v and not lab.sling.swinging(), "clean exit")


func _random_runs() -> void:
	var g = lab.glide
	var rng := RandomNumberGenerator.new()
	rng.seed = 210
	for i in 80:
		var v := Vector2.RIGHT.rotated(rng.randf_range(-PI, PI)) * rng.randf_range(1, 48)
		var start := Vector2(rng.randf_range(1, 107), 0)
		_start(start, v)
		var target: Vector2 = lab.forecast()
		g.step(25.0)
		var first: Vector2 = contact if contact.is_finite() else g.point
		_check(first.distance_to(target) < 0.002 and g.at_rest(), "forecast %d" % i)
		var finish: Vector2 = g.point
		_start(start, v)
		var clear := true
		for tick in 1500:
			g.step(1.0 / 60.0)
			for center in g.field.centers:
				if center.distance_to(g.point) < g.field.radius + g.body_radius - 0.001:
					clear = false
			if g.at_rest():
				break
		_check(clear and g.at_rest(), "no penetration %d" % i)
		_check(finish.distance_to(g.point) < 0.03, "step size agreement %d" % i)
