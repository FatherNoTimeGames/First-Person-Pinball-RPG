extends SceneTree
## Phase 2 integration checks. Use godot --headless --script res://tests/phase_2.gd
const LAB := preload("res://room/launch_lab.tscn")
const DT := 1.0 / 120.0
var lab
var checks := 0
var failures := 0
var first_hit := Vector2.INF


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	lab = LAB.instantiate()
	# Keep the Phase 2 reference shots reproducible. Phase 2.1 tests the live layout.
	lab.get_node("Chamber").dimensions = Vector3(26, 18, 42)
	lab.get_node("Chamber").bumpers_enabled = false
	lab.get_node("Glide").drag = 6.0
	lab.get_node("Glide").drag_taper = 0.0
	lab.get_node("Slingshot").full_load_seconds = 1.0
	root.add_child(lab)
	lab.set_physics_process(false)
	lab.glide.bounced.connect(_record)
	_check(lab.chamber.dimensions == Vector3(26, 18, 42), "expanded arena")
	_turns()
	_reel()
	_dual()
	_slack_and_recovery()
	_launch_into_turn()
	_stress()
	print("Phase 2  |  %d checks  |  %d failures" % [checks, failures])
	await create_timer(0.55).timeout
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func _record() -> void:
	if not first_hit.is_finite():
		first_hit = lab.glide.point


func _check(passed: bool, message: String) -> void:
	checks += 1
	if not passed:
		failures += 1
		printerr("FAIL  ", message)


func _aim(yaw: float, pitch := 0.0) -> void:
	lab.controls.angles = Vector2(pitch, yaw)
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


func _start(speed := 22.0, yaw := -90.0) -> void:
	lab.reset_room()
	first_hit = Vector2.INF
	lab.glide.point = Vector2(13, 0)
	lab.glide.velocity = Vector2(speed, 0)
	_aim(yaw)


func _turns() -> void:
	_start()
	_tap(1)
	_advance(72)
	var wide: Vector2 = lab.glide.velocity
	var original: Vector2 = lab.glide.point
	var radius: float = lab.sling.cable_length(1)
	_check(lab.sling.swinging() and lab.sling.lines[1].tension > 0, "taut line catches")
	_check(radius > 13.0 and radius < 14.0, "limited stretch")
	_check(wide.length() > 22 and wide.y > 0 and wide.x > 0, "unreeled gain and carve")
	_aim(143, 70)
	_check(lab.glide.velocity == wide and lab.glide.point == original, "view and speed independent")
	var target: Vector2 = lab.forecast()
	lab._retract(1)
	_check(
		lab.glide.velocity == wide and not lab.sling.swinging(),
		"release preserves velocity exactly"
	)
	_check(
		lab.release_speed == wide.length() and lab.catch_speed == 22, "catch and release readouts"
	)
	_advance(120)
	_check(first_hit.distance_to(target) < 0.002, "late exit laser predicts hit")
	_start()
	_tap(1)
	_advance(24)
	var early: Vector2 = lab.forecast()
	lab._retract(1)
	_advance(260)
	_check(
		first_hit.distance_to(early) < 0.002 and early.distance_to(target) > 6,
		"early exit changes contact"
	)
	_start()
	_tap(1)
	_trigger(1, true)
	_advance(72)
	var tight: Vector2 = lab.glide.velocity
	_check(
		lab.sling.cable_length(1) < radius - 0.6 and tight.angle() > wide.angle() + 0.12,
		"reeling tightens radius"
	)
	_check(tight.length() > wide.length(), "reeling adds speed")
	_trigger(1, false)
	print(
		(
			"Matched 0.60 s   wide %.2f m/s, %.1f deg   reeled %.2f m/s, %.1f deg"
			% [wide.length(), rad_to_deg(wide.angle()), tight.length(), rad_to_deg(tight.angle())]
		)
	)
	_start(22, 90)
	_tap(0)
	_advance(72)
	_check(
		lab.glide.velocity.distance_to(Vector2(wide.x, -wide.y)) < 0.001,
		"left trigger mirror symmetry"
	)
	lab.swing.arc_push = 0
	_start()
	_tap(1)
	_advance(72)
	_check(
		lab.glide.velocity.length() < 22 and lab.glide.velocity.y > 0,
		"passive arc bends and loses speed"
	)
	lab.swing.arc_push = 10
	_start(38.0)
	_tap(1)
	_advance(9)
	_check(
		lab.glide.velocity.length() < 38 and lab.glide.velocity.length() > 34,
		"assist does not boost or cap existing overspeed"
	)


func _reel() -> void:
	_start(15)
	_trigger(0, true)
	_advance(32)
	var line = lab.sling.lines[0]
	_check(
		line.attached and not line.reeling and line.rest_length == 13.0,
		"hold on free line only fires"
	)
	_trigger(0, false)
	_trigger(0, true)
	_advance(38)
	_check(line.reeling and line.rest_length < 12.9, "fresh hold reels after threshold")
	_trigger(0, false)
	var paused: float = line.rest_length
	_advance(11)
	_check(
		line.attached and not line.reeling and line.rest_length == paused,
		"releasing stops winding without dropping"
	)
	_trigger(0, true)
	_advance(32)
	_check(line.rest_length < paused and line.reeling, "second hold resumes")
	lab.controls._clear()
	_check(not line.reeling and line.attached, "focus interruption stops reeling")
	_trigger(0, false)
	lab._retract(0)
	_check(not lab.sling.swinging(), "can cut after interruption")


func _dual() -> void:
	_start()
	_tap(0)
	_aim(90)
	_tap(1)
	_advance(10)
	_check(
		lab.sling.lines[0].attached and lab.sling.lines[1].attached and not lab.sling.braced(),
		"two moving lines never brace"
	)
	_check(absf(lab.glide.point.y) < 0.001, "opposed pulls are symmetric")
	var v: Vector2 = lab.glide.velocity
	var tension: float = lab.sling.lines[1].tension
	lab._retract(0)
	_check(
		(
			not lab.sling.lines[0].attached
			and lab.sling.lines[1].attached
			and lab.sling.lines[1].tension == tension
		),
		"detach only selected cable"
	)
	_check(lab.glide.velocity == v, "cut retains momentum")
	_advance(12)
	_check(lab.glide.velocity.y < 0, "remaining cable still pulls")
	lab._retract(1)
	_check(lab.pull == null and not lab.sling.swinging(), "ordinary detaches cannot fire a launch")


func _slack_and_recovery() -> void:
	_start(22, -65)
	_tap(1)
	_advance(35)
	_check(lab.sling.lines[1].tension == 0 and lab.glide.velocity.y == 0, "approach creates slack")
	_check(
		absf(lab.glide.velocity.x - (22 - 35 * DT * lab.glide.drag)) < 0.001,
		"no assistance while slack"
	)
	_advance(72)
	_check(
		lab.sling.lines[1].tension > 0 and lab.glide.velocity.y > 0,
		"line catches after passing anchor"
	)
	_start(1.0, 0)
	_tap(0)
	_advance(60)
	_check(
		lab.at_rest() and lab.sling.lines[0].attached and not lab.sling.in_flight,
		"stop keeps slack anchor"
	)
	_aim(25)
	_tap(1)
	_trigger(0, true)
	_trigger(1, true)
	_advance(148)
	_trigger(0, false)
	_trigger(1, false)
	_check(lab.pull != null, "ordinary standstill relaunch after drifting to rest")
	lab.reset_room()
	_check(
		lab.at_rest() and not lab.sling.braced() and lab.catch_speed == 0,
		"reset clears launch and swing"
	)


func _launch_into_turn() -> void:
	lab.reset_room()
	_aim(30)
	_tap(0)
	_aim(-30)
	_tap(1)
	_trigger(0, true)
	_trigger(1, true)
	_advance(156)
	_trigger(0, false)
	_trigger(1, false)
	_advance(75)
	_check(
		lab.pull == null and lab.sling.in_flight and not lab.sling.swinging(),
		"launch hands off free lines"
	)
	_aim(-90)
	_tap(1)
	_advance(24)
	var before: Vector2 = lab.glide.point
	var speed: Vector2 = lab.glide.velocity
	var rest: float = lab.sling.lines[1].rest_length
	var arc: PackedVector2Array = lab.swing.forecast(lab.glide, lab.sling)
	_check(
		(
			lab.glide.point == before
			and lab.glide.velocity == speed
			and lab.sling.lines[1].rest_length == rest
		),
		"preview is read-only"
	)
	first_hit = Vector2.INF
	_advance(110)
	_check(first_hit.distance_to(arc[-1]) < 0.002, "arc stops at actual first contact")
	_check(
		lab.sling.swinging() and is_equal_approx(lab.view.position.y, lab.eye_height),
		"rebound stays anchored and level"
	)
	_start(14.0)
	_tap(0)
	_trigger(0, true)
	_advance(35)
	arc = lab.swing.forecast(lab.glide, lab.sling)
	_advance(24)
	_check(
		arc[6].distance_to(lab.glide.point) < 0.002,
		"held reel preview matches 0.2 s of actual play"
	)
	_trigger(0, false)


func _stress() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	for n in 32:
		_start(rng.randf_range(5, 38), rng.randf_range(-180, 180))
		_tap(0)
		if n % 2 == 0:
			_aim(rng.randf_range(-180, 180), rng.randf_range(-70, 65))
			_tap(1)
		if n % 3 != 0:
			_trigger(0, true)
		var okay := true
		for i in 300:
			lab._physics_process(DT)
			var g = lab.glide
			okay = (
				okay
				and g.point.is_finite()
				and g.velocity.is_finite()
				and g.point == g.point.clamp(g.bounds.position, g.bounds.end)
				and is_equal_approx(lab.view.position.y, lab.eye_height)
			)
		_check(okay, "bounded horizontal motion %d" % n)
		_trigger(0, false)
