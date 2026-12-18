extends SceneTree
## Run from the project root with godot --headless --script res://tests/phase_1.gd
const LAB := preload("res://room/launch_lab.tscn")
const DT := 1.0 / 120.0
var lab
var failures := 0
var checks := 0
var first_hit: Vector2
var velocity_before_hit: Vector2
var velocity_after_hit: Vector2


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL  ", description)


func _run() -> void:
	lab = LAB.instantiate()
	# Keep the Phase 2 reference shots reproducible. Phase 2.1 tests the live layout.
	lab.get_node("Chamber").dimensions = Vector3(26, 18, 42)
	lab.get_node("Chamber").bumpers_enabled = false
	lab.get_node("Glide").drag = 6.0
	lab.get_node("Glide").drag_taper = 0.0
	lab.get_node("Slingshot").full_load_seconds = 1.0
	lab.get_node("Slingshot").load_resistance = 0.0
	root.add_child(lab)
	lab.set_physics_process(false)
	lab.glide.bounced.connect(_record)
	_controls()
	_loading()
	_routes()
	_floor_skating()
	_elasticity()
	_inputs()
	_sweep()
	print("Phase 1  |  %d checks  |  %d failures" % [checks, failures])
	await create_timer(0.5).timeout
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func _record() -> void:
	if lab.impacts == 1:
		first_hit = lab.glide.point
		velocity_after_hit = lab.glide.velocity


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _axis(axis: int, amount: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = amount
	_send(ev)


func _trigger(index: int, down: bool) -> void:
	_axis(4 + index, 1.0 if down else 0.0)


func _tap(i: int) -> void:
	_trigger(i, true)
	_trigger(i, false)


func _pair(gap: float = 0.0) -> void:
	_trigger(0, false)
	lab.sling.step(gap)
	_trigger(1, false)


func _hold(seconds: float) -> void:
	for i in 2:
		_trigger(i, true)
	lab.sling.step(seconds)


func _aim(pitch: float, yaw: float = 0.0) -> void:
	lab.controls.angles = Vector2(pitch, yaw)
	lab._place_view()


func _set_pair(side: int, first: int = 0) -> void:
	_aim(0, -55 * side)
	_tap(first)
	_aim(0, 20 * side)
	_tap(1 - first)


func _controls() -> void:
	_check(lab.glide.at_rest() and not lab.sling.braced(), "standstill start")
	var start: Vector2 = lab.glide.point
	_axis(JOY_AXIS_RIGHT_Y, -1)
	lab._physics_process(0.16)
	_axis(JOY_AXIS_RIGHT_Y, 0)
	_check(
		lab.controls.angles.x > 10.0 and lab.glide.point == start, "stick aim does not move player"
	)
	_trigger(1, true)
	_axis(5, 0.27)
	_check(lab.sling.lines[1].down and lab.sling.lines[1].attached, "analog threshold hysteresis")
	_axis(5, 0.05)
	var original: Vector3 = lab.sling.lines[1].anchor
	_aim(-32.0)
	_trigger(0, true)
	lab._physics_process(1.7)
	_trigger(0, false)
	_check(
		lab.sling.lines[1].anchor == original and lab.sling.braced(), "RT then LT stay independent"
	)
	_check(lab.sling.prediction() == Vector2.ZERO, "holding the firing press never loads")
	lab._retract(1)
	_check(not lab.sling.lines[0].attached and not lab.sling.lines[1].attached, "clear at rest")
	_aim(-89.8, 0)
	_tap(1)
	_check(not lab.sling.lines[1].attached, "directly underfoot gives no horizontal pull")
	_check(
		not lab.chamber.hit(lab.view.position, Vector3.UP).is_finite(), "overhead has no direction"
	)
	_aim(25, 70)
	_tap(1)
	_check(
		is_equal_approx(absf(lab.sling.lines[1].anchor.x), lab.chamber.dimensions.x * 0.5),
		"side wall hit is under reticle"
	)
	_aim(0, -180)
	_check(absf(lab.aim_point().z) < 0.001, "look back at near wall")


func _loading() -> void:
	lab.reset_room()
	_set_pair(1)
	_trigger(0, true)
	lab._physics_process(0.54)
	_trigger(0, false)
	var load_l: float = lab.sling.lines[0].tension
	lab._physics_process(2.0)
	_check(
		load_l > 0.1 and lab.sling.lines[0].tension == load_l and lab.sling.lines[1].tension == 0.0,
		"one-sided hold, release and retain"
	)
	_check(lab.glide.at_rest() and lab.glide.point == lab.start, "brace stays fixed")
	_hold(0.60)
	_check(lab.sling.lines[0].tension > load_l and lab.sling.ready_pair(), "hold again resumes")
	var v: Vector2 = lab.sling.prediction()
	_trigger(0, false)
	lab._physics_process(0.8)
	_check(lab.sling.prediction().y < v.y, "unequal tightening changes launch")
	lab._retract(0)
	_trigger(1, false)
	lab._physics_process(0.2)
	_check(
		not lab.sling.lines[0].attached and lab.sling.lines[1].attached and lab.glide.at_rest(),
		"left retract disarms the loaded pair"
	)
	lab.reset_room()
	_aim(0)
	_tap(0)
	_aim(0, -180)
	_tap(1)
	_hold(2)
	_pair()
	_check(lab.glide.at_rest() and lab.sling.braced(), "opposite inputs do not invent a launch")
	_hold(0.5)
	lab.controls._clear()
	lab._physics_process(0.5)
	_check(lab.sling.braced(), "focus loss cancels pending action")


func _routes() -> void:
	for side in [1, -1]:
		for first in 2:
			lab.reset_room()
			_set_pair(side, first)
			_hold(1.5)
			var v: Vector2 = lab.sling.prediction()
			var expected: Vector2 = lab.forecast()
			_aim(7, 125)
			_pair(0.12)
			_check(
				lab.pull != null and lab.glide.velocity == Vector2.ZERO, "release starts from rest"
			)
			if lab.pull == null:
				continue
			lab._physics_process(lab.pull.duration())
			_check(
				(
					lab.glide.velocity.is_equal_approx(v)
					and not lab.sling.lines[0].attached
					and not lab.sling.lines[1].attached
				),
				"paired tap releases both on forecast"
			)
			var before: Basis = lab.view.basis
			first_hit = Vector2.INF
			for t in 900:
				velocity_before_hit = lab.glide.velocity
				lab._physics_process(DT)
				if lab.impacts > 0:
					break
			_check(
				(
					first_hit.distance_to(expected) < 0.001
					and expected.y * side > lab.chamber.dimensions.x * 0.113
					and expected.y * side < lab.chamber.dimensions.x * 0.377
					and is_equal_approx(expected.x, lab.glide.bounds.end.x)
				),
				"contact matches called band and preview"
			)
			_check(
				(
					lab.view.basis.is_equal_approx(before)
					and velocity_before_hit.x > 0
					and velocity_after_hit.x < 0
				),
				"rebound leaves aim alone"
			)
			var speed: Vector2 = lab.glide.velocity
			_aim(-5, 0)
			_check(lab.glide.velocity == speed, "manual look does not redirect")
			for t in 900:
				lab._physics_process(DT)
				if lab.glide.at_rest():
					break
			var rest: Vector2 = lab.glide.point
			_check(
				lab.glide.at_rest() and rest.x > 4 and rest.x < 32 and absf(rest.y) < 8.5,
				"drag stops in open space"
			)
			_aim(0, side * 155)
			_tap(1)
			_aim(0, -side * 162)
			_tap(0)
			_hold(1.5)
			_pair()
			_check(
				lab.pull != null and lab.pull.velocities[-1].x < -10.0 and lab.glide.point == rest,
				"same slingshot relaunches from new position"
			)
			print("Route ", side, "  first trigger ", first, "  hit ", first_hit, "  rest ", rest)
	lab.reset_room()
	_set_pair(1)
	_hold(0.57)
	var short: Vector2 = lab.forecast()
	_pair()
	lab._physics_process(5.0)
	_check(
		lab.impacts == 0 and lab.glide.at_rest() and lab.glide.point.distance_to(short) < 0.001,
		"short launch predicts actual stop"
	)


func _floor_skating() -> void:
	lab.reset_room()
	var eye: float = lab.eye_height
	var e: Vector3 = lab.view.position
	_check(e.is_equal_approx(Vector3(0, eye, -3)), "fixed eye above the floor")
	_check(
		is_zero_approx(lab.chamber.position.y - lab.chamber.dimensions.y * 0.5),
		"floor at world zero"
	)
	_set_pair(1)
	_hold(1.5)
	var expected: Vector2 = lab.sling.prediction()
	_pair()
	lab.reset_room()
	_aim(70, -55)
	_tap(0)
	_aim(-57, 20)
	_tap(1)
	_hold(1.5)
	_check(is_equal_approx(lab.sling.lines[0].anchor.y, lab.chamber.dimensions.y), "ceiling latch")
	_check(is_zero_approx(lab.sling.lines[1].anchor.y), "floor latch")
	_check(
		lab.sling.prediction().length() < expected.length(),
		"steep cables deliver less horizontal speed than the reference route"
	)
	_pair()
	var flat := true
	for step in 840:
		lab._physics_process(DT)
		var pos: Vector3 = lab.view.position
		flat = (
			flat
			and is_equal_approx(pos.y, eye)
			and Vector2(-pos.z, pos.x).is_equal_approx(lab.glide.point)
		)
	_check(
		flat and lab.impacts == 0 and lab.at_rest(),
		"fixed height from steep launch through the predicted short glide"
	)
	_aim(0, -90)
	_tap(0)
	_aim(-40, -90)
	_tap(1)
	_hold(1.5)
	_pair()
	_check(
		(
			lab.pull != null
			and absf(lab.pull.velocities[-1].x) < 0.0001
			and lab.pull.velocities[-1].y > 1
		),
		"pure sideways relaunch"
	)
	var down_room: float = lab.glide.point.x
	for tick in 600:
		lab._physics_process(DT)
		if lab.impacts > 0 or lab.at_rest():
			break
	_check(
		(
			lab.impacts == 1
			and lab.glide.velocity.y < 0.0
			and is_equal_approx(lab.view.position.y, eye)
			and is_equal_approx(-lab.view.position.z, down_room)
		),
		"side wall rebounds horizontally at fixed height"
	)
	_check(
		is_equal_approx(first_hit.y, lab.chamber.dimensions.x * 0.5 - lab.glide.body_radius),
		"lateral bound uses width, not room height"
	)
	lab.reset_room()


func _symmetric_trial(angle: float, tension: float, pitch := 0.0) -> float:
	lab.reset_room()
	_aim(pitch, angle)
	_tap(0)
	_aim(pitch, -angle)
	_tap(1)
	_hold(lab.sling.hold_seconds + tension * lab.sling.full_load_seconds)
	var path = lab.sling.solution()
	var predicted: Vector2 = lab.sling.prediction()
	var stop: Vector2 = lab.forecast()
	var length: float = lab.sling.cable_length(0)
	var peak_energy: float = 0.5 * lab.sling.player_mass_kg * predicted.length_squared()
	_check(peak_energy <= 1.001 * path.energy_joules, "speed is bounded by stored energy")
	_check(absf(predicted.y) < 0.001, "mirrored cables cancel lateral pull")
	_pair()
	_check(lab.pull == path, "release uses previewed trajectory")
	if lab.pull == null:
		return 0.0
	var half: float = path.duration() * 0.5
	lab._physics_process(half)
	_check(
		lab.glide.velocity.length() > 0.0 and lab.glide.velocity.length() < predicted.length(),
		"finite acceleration"
	)
	lab._physics_process(half)
	_check(
		lab.pull == null and lab.glide.velocity.is_equal_approx(predicted),
		"coast starts at predicted exit"
	)
	_check(
		not lab.sling.braced() and lab.forecast().distance_to(stop) < 0.005,
		"forecast includes powered travel"
	)
	print(
		(
			"Cable %.2f m  load %.0f%%  pitch %.1f  exit %.2f m/s"
			% [length, 100 * tension, pitch, predicted.length()]
		)
	)
	return predicted.length()


func _elasticity() -> void:
	var near_speed := _symmetric_trial(45.0, 1.0)
	var far_speed := _symmetric_trial(30.0, 1.0)
	var half_load := _symmetric_trial(30.0, 0.5)
	_check(
		far_speed > near_speed and far_speed > half_load, "distance and tension each affect speed"
	)
	var floor_speed := _symmetric_trial(10, 1.0, -30.0)
	var ceiling_speed := _symmetric_trial(10, 1.0, 30.0)
	_check(
		ceiling_speed > floor_speed,
		"longer ceiling shot beats short floor shot at matched absolute pitch"
	)
	# Hold angle, force and mass constant. In a straight release both ropes go slack.
	# Doubling stretched span doubles available energy and multiplies speed by sqrt(2).
	lab.reset_room()
	var speeds: Array[float] = []
	for span in [6.0, 12.0]:
		for i in 2:
			var hit: Vector3 = lab.view.position + Vector3.FORWARD * span
			lab.sling.press(i, hit)
			lab.sling.release(i)
		_hold(1.5)
		var solution = lab.sling.solution()
		var energy: float = lab.sling.full_tension_n * span * 0.25 / 1.25
		_check(absf(solution.energy_joules - energy) < 0.1, "independent stored energy check")
		var speed: float = lab.sling.prediction().length()
		speeds.append(speed)
		_check(
			absf(0.5 * lab.sling.player_mass_kg * speed * speed / energy - 1.0) < 0.001,
			"spring work converts to kinetic energy"
		)
		_pair()
		lab.reset_room()
	_check(
		absf(speeds[1] / speeds[0] - sqrt(2.0)) < 0.001,
		"same heading and tension isolate length effect"
	)
	# A high side anchor can drive the player into a wall before its spring is slack.
	lab.glide.point = Vector2(20.0, lab.glide.bounds.end.y - 0.1)
	lab._place_view()
	for i in 2:
		lab.sling.press(i, lab.view.position + Vector3(1, 3, 0))
		lab.sling.release(i)
	_hold(1.5)
	var wall: Vector2 = lab.forecast()
	_pair()
	lab._physics_process(0.5)
	_check(
		(
			lab.impacts == 1
			and first_hit.distance_to(wall) < 0.001
			and velocity_after_hit.y < 0
			and lab.glide.point.y < wall.y
		),
		"first contact interrupts the powered pull"
	)
	lab.reset_room()


func _inputs() -> void:
	lab.reset_room()
	for i in 2:
		_aim(0, -20.0 if i else 36.0)
		for pressed in [true, false]:
			var m := InputEventMouseButton.new()
			m.button_index = MOUSE_BUTTON_RIGHT if i else MOUSE_BUTTON_LEFT
			m.pressed = pressed
			_send(m)
	_check(lab.sling.braced(), "mouse latches both")
	for pressed in [true, false]:
		var k := InputEventKey.new()
		k.physical_keycode = KEY_R
		k.pressed = pressed
		_send(k)
	_check(not lab.sling.braced() and lab.glide.point == lab.start, "keyboard reset")
	var viewport := root.get_visible_rect().size
	for gesture in 2:
		for pressed in [true, false]:
			for i in 2:
				_aim(0, -20 if i else 36)
				var touch := InputEventScreenTouch.new()
				touch.index = i
				touch.pressed = pressed
				touch.position = Vector2(100 if not i else viewport.x - 100, viewport.y - 55)
				lab.controls._input(touch)
			if pressed and gesture == 1:
				lab._physics_process(1.5)
	_check(not lab.at_rest(), "multi-touch latch, load and launch")
	for pressed in [true, false]:
		var b := InputEventJoypadButton.new()
		b.button_index = JOY_BUTTON_Y
		b.pressed = pressed
		_send(b)
	_check(lab.glide.at_rest() and lab.glide.point == lab.start, "controller reset")


func _sweep() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 410
	var glide = lab.glide
	for i in 150:
		lab.reset_room()
		glide.point = Vector2(
			rng.randf_range(glide.bounds.position.x + 0.01, glide.bounds.end.x - 0.01),
			rng.randf_range(glide.bounds.position.y + 0.01, glide.bounds.end.y - 0.01)
		)
		glide.velocity = (
			Vector2.RIGHT.rotated(rng.randf_range(-PI, PI)) * rng.randf_range(0.4, 38.0)
		)
		var target: Vector2 = glide.forecast(glide.velocity)
		var initial: Vector2 = glide.point
		var v: Vector2 = glide.velocity
		first_hit = Vector2.INF
		glide.step(10.0)
		var finished: Vector2 = glide.point
		var test_end: Vector2 = first_hit if first_hit.is_finite() else finished
		_check(test_end.distance_to(target) < 0.002, "random first hit or stop %d" % i)
		glide.point = initial
		glide.velocity = v
		for frame in 700:
			glide.step(1.0 / 60.0)
			if glide.at_rest():
				break
		_check(
			finished.distance_to(glide.point) < 0.005 and glide.at_rest(),
			"tick-independent stop %d" % i
		)
	lab.reset_room()
	glide.point = glide.bounds.end
	glide.velocity = Vector2(12, 12)
	glide.step(0.01)
	_check(
		glide.velocity.x < 0 and glide.velocity.y < 0 and lab.impacts == 1,
		"corner reflects both axes once"
	)
