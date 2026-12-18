extends SceneTree
## Exercise live inputs and the actual scene, including motion on both sides of a release.
const LAB := preload("res://single_grapple/single_grapple.tscn")
const DT := 1.0 / 120.0
const START := Vector2(3, 0)
const TARGET := Vector2(24, 13)
var lab
var rig
var g
var checks := 0
var failures := 0
var first := Vector2.INF


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL  ", description)


func _record() -> void:
	if not first.is_finite():
		first = g.point


func _run() -> void:
	var entry: String = ProjectSettings.get_setting("application/run/main_scene")
	_check(entry == LAB.resource_path, "Play Project opens the single-grapple room")
	_check(
		InputMap.has_action("grapple_right"), "primary action supplies the shared trigger threshold"
	)
	lab = load(entry).instantiate()
	root.add_child(lab)
	lab.set_physics_process(false)
	rig = lab.sling
	g = lab.glide
	g.bounced.connect(_record)
	_launch()
	_reel()
	_range()
	_pulls()
	_hop()
	_hop_directions()
	_hop_cable()
	_hop_launch()
	_hop_touch()
	_alternatives()
	_trigger_sharing()
	_straight_launch()
	_arena()
	_aim_assist()
	_wrap_sizes()
	_momentum()
	_run_stats()
	print("One grapple  |  %d checks  |  %d failures" % [checks, failures])
	await create_timer(0.6).timeout
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func _start(at := START, velocity := Vector2.ZERO) -> void:
	lab.controls._clear()
	lab.reset_room()
	g.point = at
	g.velocity = velocity
	first = Vector2.INF
	lab._place_view()


func _aim(to: Vector2) -> void:
	lab.controls.angles = Vector2(0, -rad_to_deg((to - g.point).angle()))
	lab._place_view()


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _axis(axis: JoyAxis, amount: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = amount
	_send(event)


func _rt(down: bool) -> void:
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0 if down else 0.0)


func _button(code: JoyButton, down := true) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = down
	_send(event)


func _tap(code: JoyButton) -> void:
	_button(code)
	_button(code, false)


func _advance(ticks: int) -> void:
	for tick in ticks:
		lab._physics_process(DT)


func _charge(lean: float, duration := 200) -> void:
	_start()
	_aim(TARGET)
	_rt(true)
	if lean != 0:
		_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	_axis(JOY_AXIS_LEFT_X, lean)
	_advance(duration)


func _finish_pull() -> void:
	for i in 250:
		if not rig.launching():
			break
		_advance(1)
	_check(not rig.launching() and rig.line == null, "launch hands off to glide")


func _launch() -> void:
	_start()
	_check(not lab.aim_point().is_finite(), "far end out of range")
	_rt(true)
	_rt(false)
	_check(rig.line == null, "no out-of-range catch")
	_aim(TARGET)
	_check(lab.aim_point().is_finite(), "bumper reachable")
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	_check(rig.charging(), "LT tap holds the same single anchor")
	_tap(JOY_BUTTON_B)
	_rt(true)
	_advance(99)
	_check(rig.charging() and rig.line.tension > 0.5, "resistance slows the second half")
	_advance(100)
	_check(rig.line.tension == 1.0 and g.point == START, "braced at full charge")
	_tap(JOY_BUTTON_B)
	_rt(false)
	_check(g.at_rest() and rig.line == null, "B cancels without launching")
	_rt(true)
	_advance(1)
	_rt(false)
	_check(rig.charging() and g.at_rest(), "short press retains the anchor")
	_rt(true)
	_advance(45)
	lab.controls._clear()
	_rt(false)
	_check(rig.line == null and g.at_rest(), "focus loss cannot launch")
	var straight := (TARGET - START).normalized()
	var neutral := 0.0
	for lean in [0.0, -1.0, 1.0, 0.6]:
		_charge(lean)
		var preview: Dictionary = rig.preview()
		var endpoint: Vector2 = preview.points[-1]
		var length: float = rig.line.route.length
		_check(g.at_rest() and rig.charging(), "preview is private")
		_rt(false)
		_check(rig.charging(), "release retains windup")
		_tap(JOY_BUTTON_A)
		_check(rig.launching(), "A powers the launch")
		_finish_pull()
		var turn := straight.angle_to(g.velocity)
		if lean == 0.0:
			neutral = g.velocity.length()
			_check(absf(turn) < 0.001, "neutral follows anchor")
			_check(absf(neutral - sqrt(12.0 * length)) < 0.05, "elastic work")
		else:
			_check(turn * lean > 0.04, "analog steering changes exit heading")
		_check(absf(preview.speed - g.velocity.length()) < 0.04, "preview speed")
		_check(not g.hopping(), "held steer cannot become a hop")
		for i in 1000:
			if first.is_finite() or g.at_rest():
				break
			_advance(1)
		var actual: Vector2 = first if first.is_finite() else g.point
		_check(actual.distance_to(endpoint) < 0.05, "first collision or stop matches guide")
		_check(is_equal_approx(lab.view.position.y, lab.eye_height), "horizontal floor")
	_charge(0, 60)
	_check(rig.preview().speed < neutral, "partial charge reduces speed")
	_rt(false)
	_tap(JOY_BUTTON_A)
	_advance(15)
	_axis(JOY_AXIS_LEFT_X, -1)
	_finish_pull()
	_check(absf(straight.angle_to(g.velocity)) < 0.001, "heading stays fixed after release")
	_tap(JOY_BUTTON_Y)
	_check(g.point == START and g.at_rest() and rig.line == null, "Y resets room")
	_start(Vector2(70, 0))
	lab.controls.angles.x = -8
	_rt(true)
	_advance(200)
	var near: float = rig.preview().speed
	_check(is_zero_approx(rig.line.anchor.y), "floor anchor")
	_tap(JOY_BUTTON_B)
	_rt(false)
	lab.controls.angles.x = -3
	_rt(true)
	_advance(200)
	_check(rig.preview().speed > near, "longer floor cable at equal charge")
	_rt(false)
	_tap(JOY_BUTTON_A)
	_finish_pull()
	_check(g.velocity.x > 0, "relaunch away from spawn")


func _reel() -> void:
	_start(Vector2(10, 58), Vector2(0, 20))
	_aim(Vector2(10, 100))
	_rt(true)
	var anchor: Vector3 = rig.line.anchor
	_check(rig.swinging() and rig.line.reeling, "first press reels without another trigger edge")
	_advance(1)
	_check(g.velocity.y > 20 and rig.line.tension > 0, "winch acts while closing quickly")
	_rt(false)
	_check(not rig.line.reeling and rig.line.anchor == anchor, "release stays attached")
	_advance(70)
	_check(rig.line.rest <= rig.line.route.length and rig.line.rest < 32, "spool took up slack")
	var before: float = g.velocity.y
	_aim(Vector2(10, -42))
	_rt(true)
	_advance(1)
	_check(g.velocity.y > before and rig.line.anchor == anchor, "resume immediate on original line")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.26)
	_check(rig.line.reeling, "trigger hysteresis")
	_rt(false)
	_tap(JOY_BUTTON_X)
	_tap(JOY_BUTTON_LEFT_SHOULDER)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	_check(rig.line.anchor == anchor and not rig.side_active(), "single line ownership")
	var velocity: Vector2 = g.velocity
	_tap(JOY_BUTTON_B)
	_check(rig.line == null and g.velocity == velocity, "manual cut preserves momentum")
	_start(Vector2(10, 58), Vector2(18, 0))
	_aim(Vector2(10, 100))
	_rt(true)
	var arc: PackedVector2Array = rig.preview().points
	_advance(4)
	_check(g.point.distance_to(arc[1]) < 0.001, "moving preview includes reel")
	_rt(false)
	_advance(28)
	_check(g.velocity.y > 0 and rig.swinging(), "carve survives trigger release")
	lab.controls._clear()
	_check(rig.swinging() and not rig.line.reeling, "interruption stops winch without cutting")
	_start(Vector2(10, 58), Vector2(0.07, 0))
	_aim(Vector2(10, 100))
	_rt(true)
	_rt(false)
	_advance(150)
	_check(g.at_rest() and rig.swinging(), "stopping never breaks a normal line")
	_rt(true)
	_check(rig.charging(), "stopped line can charge again")
	_rt(false)


func _range() -> void:
	_start(Vector2(14, 13), Vector2(1, 0))
	_aim(Vector2(0, 13))
	_rt(true)
	_rt(false)
	g.point = Vector2(34, 13)
	rig.line.rest = 34.1
	var arc: PackedVector2Array = rig.preview().points
	_check(rig.line.route.bends.is_empty(), "forecast does not mutate bends")
	_advance(4)
	_check(not rig.line.route.bends.is_empty(), "live route wraps")
	_check(g.point.distance_to(arc[1]) < 0.001, "wrapped forecast")
	g.point = Vector2(14, 13)
	_advance(1)
	_check(rig.line.route.bends.is_empty(), "route unwraps on return")
	g.point = Vector2(34, 13)
	g.velocity = Vector2(1, 0)
	rig.max_anchor_distance = 34.05
	var v: Vector2 = g.velocity
	rig.advance(0, 0)
	_check(rig.line == null and g.velocity == v, "wrap alone can exceed limit without a kick")
	rig.max_anchor_distance = 56
	_start(Vector2(8, 0), Vector2(18, 0))
	_aim(Vector2(0, 0))
	_rt(true)
	g.point.x = 56
	rig.advance(0, 0)
	_check(rig.line != null, "at maximum still attached")
	g.point.x = 56.01
	v = g.velocity
	rig.advance(0, 0)
	_check(rig.line == null and g.velocity == v, "over limit breaks seamlessly")
	_advance(2)
	_check(rig.line == null, "held RT never refires on break")
	_rt(false)


func _pulls() -> void:
	for side in [-1, 1]:
		var button := JOY_BUTTON_LEFT_SHOULDER if side < 0 else JOY_BUTTON_RIGHT_SHOULDER
		_start()
		_tap(button)
		_check(g.at_rest() and rig.line == null, "no side pull from rest")
		_start(START, Vector2(18, 0))
		_aim(Vector2(0, 0))
		_tap(button)
		_check(g.velocity.y * side > 4 and rig.line == null, "tap relative to travel")
		_check(absf(g.velocity.length() - 18) < 0.001, "tap preserves speed")
		_start(START, Vector2(18, 0))
		_button(button)
		_advance(18)
		_check(rig.side_active() and rig.line.anchor.x * side > 15, "hold reaches farther")
		_check(absf(g.velocity.y) < 0.5, "hold has no tap impulse")
		var anchor: Vector3 = rig.line.anchor
		_rt(true)
		_rt(false)
		_advance(45)
		_check(
			g.velocity.y * side > 1 and rig.line.anchor == anchor, "smooth curve and only one hook"
		)
		var v: Vector2 = g.velocity
		_button(button, false)
		_check(g.velocity == v and rig.line == null, "bumper release coasts")
	_start(Vector2(24, 0), Vector2(10, 0))
	_button(JOY_BUTTON_RIGHT_SHOULDER)
	_advance(18)
	_check(rig.line.anchor.x < 13 and rig.line.anchor.y > 0, "nearest bumper blocks floor ray")
	_tap(JOY_BUTTON_LEFT_SHOULDER)
	_check(rig.side_active(), "second bumper cannot form a second cable")
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)


func _hop() -> void:
	_start(START, Vector2(20, 0))
	_aim(Vector2(0, 0))
	_axis(JOY_AXIS_LEFT_X, 1)
	_advance(50)
	_check(absf(g.point.y - g.hop_distance) < 0.001, "one travel-relative hop")
	_check(g.velocity.y == 0 and g.velocity.x > 18, "hop does not rotate or brake")
	_axis(JOY_AXIS_LEFT_X, 0)
	_axis(JOY_AXIS_LEFT_X, -1)
	_advance(25)
	_check(absf(g.point.y) < 0.001, "center rearms opposite hop")
	_axis(JOY_AXIS_LEFT_X, 0)
	_start(Vector2(10, 99), Vector2(12, 0))
	_axis(JOY_AXIS_LEFT_X, 1)
	_advance(30)
	_check(g.point.y <= g.bounds.end.y and g.velocity.y == 0, "wall clips hop")
	_axis(JOY_AXIS_LEFT_X, 0)
	_start(Vector2(24, 9.5), Vector2(3, 0))
	_axis(JOY_AXIS_LEFT_X, 1)
	_advance(24)
	_check(g.point.distance_to(TARGET) >= 2.949, "hop sweeps bumper")
	_axis(JOY_AXIS_LEFT_X, 0)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	_send(event)


func _touch_action(pad: int, down: bool, finger: int) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = lab.controls.touch_rect(pad, root.get_visible_rect().size).get_center()
	event.pressed = down
	root.push_input(event, true)


func _alternatives() -> void:
	_start()
	_aim(TARGET)
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = down
		_send(event)
		_advance(100 if down else 4)
	_check(g.at_rest() and rig.charging(), "keyboard release holds")
	_key(KEY_SHIFT, true)
	_key(KEY_RIGHT, true)
	_advance(15)
	_key(KEY_SHIFT, false)
	_key(KEY_RIGHT, false)
	_check(rig.line.offset_degrees > 0 and not g.hopping(), "keyboard adjusts with shift")
	_key(KEY_SPACE, true)
	_key(KEY_SPACE, false)
	_advance(2)
	_check(not g.at_rest(), "keyboard launch")
	_start()
	_aim(TARGET)
	var input = lab.controls
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 2
		event.position = (
			input.touch_rect(input.Pad.GRAPPLE, root.get_visible_rect().size).get_center()
		)
		event.pressed = down
		root.push_input(event, true)
		_advance(100 if down else 4)
	_check(g.at_rest() and rig.charging(), "touch release holds")
	_touch_action(input.Pad.LEAN_LEFT, true, 5)
	_advance(12)
	_touch_action(input.Pad.LEAN_LEFT, false, 5)
	_check(rig.line.offset_degrees < 0 and not g.hopping(), "touch aims")
	_touch_action(input.Pad.LAUNCH, true, 5)
	_touch_action(input.Pad.LAUNCH, false, 5)
	_advance(1)
	_check(not g.at_rest(), "touch launch")
	_start(START, Vector2(18, 0))
	for key in [KEY_LEFT, KEY_C]:
		for down in [true, false]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			event.pressed = down
			_send(event)
		_advance(25)
		if key == KEY_LEFT:
			_check(absf(g.point.y + g.hop_distance) < 0.001, "keyboard left hop")
	_check(g.velocity.y > 1, "keyboard side pull after a hop")
	_charge(0.4)
	_rt(false)
	_tap(JOY_BUTTON_A)
	_finish_pull()
	_axis(JOY_AXIS_LEFT_X, 1)
	_check(not g.hopping(), "partial launch lean needs a fresh flick")
	_axis(JOY_AXIS_LEFT_X, 0)
	_start(START, Vector2(15, 0))
	_aim(TARGET)
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 4
		event.position = (
			input.touch_rect(input.Pad.GRAPPLE, root.get_visible_rect().size).get_center()
		)
		event.pressed = down
		root.push_input(event, true)
		_check(rig.swinging() and rig.line.reeling == down, "touch can pause reeling")
	_advance(3)
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 4
		event.position = input.touch_rect(input.Pad.CUT, root.get_visible_rect().size).get_center()
		event.pressed = down
		root.push_input(event, true)
	_check(rig.line == null, "touch cuts the line")


func _trigger_sharing() -> void:
	for owner in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var other := (
			JOY_AXIS_TRIGGER_RIGHT if owner == JOY_AXIS_TRIGGER_LEFT else JOY_AXIS_TRIGGER_LEFT
		)
		_start()
		_aim(TARGET)
		_axis(owner, 1)
		_advance(40)
		var anchor: Vector3 = rig.line.anchor
		_aim(Vector2(24, -13))
		_axis(other, 1)
		_axis(other, 0)
		_check(
			rig.charging() and rig.line.anchor == anchor, "other release cannot fire or retarget"
		)
		_axis(other, 1)
		_axis(owner, 0)
		_check(rig.charging(), "first trigger's release stays braced")
		var full: float = rig.line.tension
		_axis(JOY_AXIS_LEFT_X, 1)
		_advance(15)
		var partial: float = rig.line.tension
		_check(
			partial < full and partial > 0 and rig.line.offset_degrees > 0,
			"bleed tension while steering"
		)
		_axis(other, 0)
		_advance(2)
		_check(not g.hopping() and g.point == START, "modifier release cannot hop")
		_axis(JOY_AXIS_LEFT_X, 0)
		_axis(owner, 1)
		_advance(24)
		_check(rig.line.tension > full and rig.line.anchor == anchor, "repress reloads same anchor")
		_axis(other, 1)
		_axis(owner, 0)
		_advance(10)
		var expected: float = rig.preview().speed
		_tap(JOY_BUTTON_A)
		_check(rig.launching(), "A fires during decay")
		_finish_pull()
		_check(absf(g.velocity.length() - expected) < 0.05, "decayed preview speed")
		_axis(other, 0.94)
		_check(rig.line == null, "held second trigger never takes over")
		_axis(other, 0)
		_aim(TARGET)
		_axis(other, 1)
		_check(rig.swinging() and rig.line.reeling, "either trigger grapples while moving")
		anchor = rig.line.anchor
		_axis(owner, 1)
		_axis(other, 0)
		_axis(owner, 0.75)
		_check(not rig.line.reeling, "other trigger cannot keep winch running")
		_axis(owner, 0)
		_axis(owner, 1)
		_check(rig.line.reeling and rig.line.anchor == anchor, "fresh squeeze resumes same line")
		_axis(owner, 0)


func _straight_launch() -> void:
	_charge(0.0)
	var axis := START.direction_to(TARGET)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	_axis(JOY_AXIS_LEFT_X, 1)
	_advance(1)
	_check(rig.line.offset_degrees > 0 and rig.line.offset_degrees < 0.1, "smooth angular start")
	_advance(45)
	var offset: float = rig.line.offset_degrees
	_axis(JOY_AXIS_LEFT_X, 0)
	_advance(90)
	_check(
		offset > 5 and is_equal_approx(offset, rig.line.offset_degrees), "center holds chosen angle"
	)
	_aim(Vector2(24, -13))
	var heading := axis.rotated(deg_to_rad(offset))
	var predicted: PackedVector2Array = rig.preview().points
	var error := 0.0
	for point in predicted:
		error = maxf(error, absf(heading.cross(point - START)))
	_check(error < 0.002, "entire forecast is straight even looking away")
	_rt(false)
	_tap(JOY_BUTTON_A)
	# A partial tilt is still a steering input. A full flick now requests a hop.
	_axis(JOY_AXIS_LEFT_X, -0.45)
	for frame in 100:
		if not rig.launching():
			break
		_advance(1)
		error = maxf(error, absf(heading.cross(g.point - START)))
	_check(
		error < 0.002 and absf(heading.angle_to(g.velocity)) < 0.0001,
		"no return to the cable bearing"
	)
	_axis(JOY_AXIS_LEFT_X, 0)
	_charge(-1.0)
	_check(is_equal_approx(rig.line.offset_degrees, -rig.steering_limit), "adjustment has a limit")
	_axis(JOY_AXIS_LEFT_X, 0.6)
	_advance(24)
	_check(rig.line.offset_degrees > -rig.steering_limit, "countersteer adjusts held direction")
	_tap(JOY_BUTTON_B)
	_rt(false)
	_charge(0)
	_check(rig.line.offset_degrees == 0, "new anchor starts straight")
	_rt(false)


func _arena() -> void:
	_start()
	var field = g.field
	var size: Vector3 = lab.chamber.dimensions
	_check(size.x == size.z and size.z == 200, "square arena")
	_check(field.centers.size() == 14, "all obstacle pairs fit")
	var counts := [0, 0, 0]
	for i in field.centers.size():
		var kind: int = field.kinds[i]
		counts[kind] += 1
		var center: Vector2 = field.centers[i]
		var radius: float = field.radii[i]
		_check(absf(radius - (2.5 / 3.0 if kind == 2 else 2.5)) < 0.001, "contact radius")
		_check(absf(field.heights[i] - (3.2 if kind == 0 else 18.0)) < 0.001, "contact height")
		_start(center - Vector2(6, 0), Vector2(20, 0))
		_aim(center)
		var hit: Vector3 = lab.aim_point()
		_check(absf(hit.distance_to(lab.view.position) - (6 - radius)) < 0.001, "aim uses real rim")
		var predicted: Vector2 = g.forecast(g.velocity)
		_check(
			absf(predicted.distance_to(center) - (radius + g.body_radius)) < 0.001,
			"body sweep radius"
		)
		_advance(42)
		_check(first.distance_to(predicted) < 0.002, "first impact matches guide")
		var speed := 28.2 if kind == 0 else 17.0
		_check(absf(g.velocity.length() - speed) < 0.7 and g.velocity.x < 0, "only red boosts")
		var high := Vector3(lab.view.position.x, 8.0, -center.x + 6)
		var overhead: Vector3 = lab.chamber.hit(high, Vector3.FORWARD)
		_check((overhead.distance_to(high) < 6.0) == (kind != 0), "tall supports block high aim")
	_check(counts == [6, 4, 4], "bumper, pillar and pole distribution")
	_start(Vector2(1.45, 0), Vector2(-20, 0))
	_advance(8)
	_check(absf(g.velocity.x - 17.82) < 0.03, "ordinary wall retains 90 percent")
	_start(Vector2(20, 13))
	var top: Vector3 = lab.chamber.hit(Vector3(13, 8, -20), Vector3(0, -4.8, -4).normalized())
	_check(absf(top.y - 3.2) < 0.001, "exposed red cap")


func _aim_assist() -> void:
	_start()
	_aim(TARGET)
	var eye: Vector3 = lab.view.position
	var direct: Vector3 = lab.chamber.hit(eye, -lab.view.basis.z)
	_check(lab.aim_point().distance_to(direct) < 0.0001, "direct hit stays exact")
	lab.controls.angles.y = -24.6
	lab._place_view()
	var before: Vector2 = lab.controls.angles
	var corrected: Vector3 = lab.aim_point()
	_check(corrected.is_finite() and corrected.distance_to(eye) < 25, "narrow rim assist")
	_rt(true)
	_check(
		rig.line.anchor == corrected and lab.controls.angles == before,
		"HUD and shot agree without camera pull"
	)
	_tap(JOY_BUTTON_B)
	_rt(false)
	rig.max_anchor_distance = 20
	_check(not lab.aim_point().is_finite(), "assist respects cable reach")
	rig.max_anchor_distance = 56
	lab.controls.angles.y = -4
	lab._place_view()
	_check(not lab.aim_point().is_finite(), "outside reticle cone stays a miss")
	lab.controls.angles = Vector2(-32, 0)
	lab._place_view()
	_check(absf(lab.aim_point().y) < 0.001, "unassisted floor fallback")
	_start(Vector2(18.5, 0), Vector2(10, 0))
	_aim(Vector2(0, 0))
	_button(JOY_BUTTON_RIGHT_SHOULDER)
	_advance(18)
	_check(
		rig.side_active() and rig.line.anchor.y > 0.1 and rig.line.anchor.x < 14,
		"wide side assist off camera"
	)
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	_start(Vector2(18.5, 0), Vector2(10, 0))
	lab.corrections.side_assist_degrees = lab.aim_assist_degrees
	_button(JOY_BUTTON_RIGHT_SHOULDER)
	_advance(18)
	_check(absf(rig.line.anchor.y) < 0.001, "tight window would miss the side target")
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	lab.corrections.side_assist_degrees = 12.0


func _wrap_sizes() -> void:
	const Field = preload("res://room/bumper_field.gd")
	const Route = preload("res://player/cable_route.gd")
	var field := Field.new(Vector3(156, 18, 156))
	field.add_pairs(PackedVector2Array([Vector2(24, 13)]), Field.Kind.PILLAR, 2.5, 18)
	field.add_pairs(PackedVector2Array([Vector2(34, 13)]), Field.Kind.POLE, 2.5 / 3, 18)
	var route := Route.new()
	var anchor := Vector3(13, 1.65, -14)
	var tangent_ok := false
	var max_step := 0.0
	for j in range(-90, 91):
		var prior := route.length
		route.update(anchor, Vector3(13 + j * 0.1, 1.65, -40), field)
		if prior > 0:
			max_step = maxf(max_step, absf(route.length - prior))
		if route.bends.size() == 2:
			var a = route.bends[0]
			var b = route.bends[1]
			var edge: Vector2 = (b.entry - a.leaving).normalized()
			var normal_a: Vector2 = a.leaving - field.centers[a.index]
			var normal_b: Vector2 = b.entry - field.centers[b.index]
			tangent_ok = absf(normal_a.dot(edge)) < 0.001 and absf(normal_b.dot(edge)) < 0.001
			tangent_ok = (
				tangent_ok
				and absf(normal_a.length() - 2.5) < 0.001
				and absf(normal_b.length() - 2.5 / 3) < 0.001
			)
	_check(tangent_ok and max_step < 0.101, "continuous common tangent across mixed radii")
	for j in range(90, -91, -1):
		route.update(anchor, Vector3(13 + j * 0.1, 1.65, -40), field)
	_check(route.bends.is_empty(), "mixed route unwraps")
	route.update(Vector3(13, 17, -14), Vector3(13, 1.65, -30), field)
	_check(route.bends.size() == 1, "high cable wraps on full pillar")
	route = Route.new()
	field = Field.new(Vector3(156, 18, 156))
	field.add_pairs(PackedVector2Array([Vector2(24, 13)]), Field.Kind.BUMPER, 2.5, 3.2)
	route.update(Vector3(13, 17, -14), Vector3(13, 1.65, -30), field)
	_check(route.bends.is_empty(), "same high cable clears short bumper")


func _momentum() -> void:
	# This lane stays clear of the pillar at (108, 19) as the cable rotates.
	_start(Vector2(86, 38), Vector2(45, 0))
	_aim(Vector2(86, 65))
	_rt(true)
	_rt(false)
	_advance(72)
	_check(g.velocity.length() > 45, "unreeled carve assist gains speed above former cutoff")
	_check(is_equal_approx(rig.reel_speed, 5) and rig.reel_acceleration < 12, "slower winch")
	_start(Vector2(45, 0), Vector2(30, 0))
	_advance(120)
	_check(
		absf(g.velocity.length() - (30 - 3 * g._clock)) < 0.005 and g._clock < 1,
		"drag uses simulated time"
	)
	_start()
	var probe = g.duplicate()
	lab.add_child(probe)
	probe.copy_prediction_state(g)
	probe.point = Vector2(24, 0)
	probe.velocity = Vector2(0, 22)
	var stable := true
	var peak := 0.0
	for tick in 2400:
		probe.step(DT)
		peak = maxf(peak, probe.velocity.length())
		if not probe.velocity.is_finite() or absf(probe.point.y) > 10.051 or peak > 5000:
			stable = false
			break
	_check(stable and peak > 100, "twenty seconds of axial red rebounds remain finite")
	probe.free()


func _stick(direction: Vector2) -> void:
	_axis(JOY_AXIS_LEFT_X, direction.x)
	_axis(JOY_AXIS_LEFT_Y, -direction.y)


func _hop_directions() -> void:
	var origin := Vector2(67, 0)
	for i in 16:
		var direction := Vector2.RIGHT.rotated(TAU * i / 16.0)
		_start(origin)
		_aim(origin + Vector2(0, 10))
		_stick(direction)
		_advance(48)
		var expected: Vector2 = origin + Vector2(-direction.x, direction.y) * g.hop_distance
		_check(g.point.distance_to(expected) < 0.001, "full circle from rest using view")
		_check(
			g.at_rest() and is_equal_approx(lab.view.position.y, lab.eye_height),
			"no residual or vertical speed"
		)
		_stick(Vector2.ZERO)
		_start(origin, Vector2(17, 0))
		_aim(origin + Vector2(0, 10))
		var projected: Vector2 = g.forecast(g.velocity)
		_stick(direction)
		_advance(2)
		var release: Vector2 = rig.release_target()
		expected = projected + Vector2(direction.y, direction.x) * g.hop_distance
		_check(release.distance_to(expected) < 0.01, "free-hop guide projects remaining movement")
		_advance(38)
		_check(
			g.velocity.x > 0 and g.velocity.y == 0 and not g.hopping(), "glide heading preserved"
		)
		_stick(Vector2.ZERO)
	_start(origin)
	_stick(Vector2.UP)
	_advance(3)
	_check(g.hopping(), "hop spans multiple frames")
	lab.controls._clear()
	_check(not g.hopping(), "interruption stops hop")
	_stick(Vector2.DOWN)
	_advance(4)
	_tap(JOY_BUTTON_Y)
	_advance(30)
	_check(g.point == START and not g.hopping(), "restart clears active hop")
	_stick(Vector2.ZERO)

	_stick(Vector2.RIGHT)
	_tap(JOY_BUTTON_Y)
	_advance(30)
	_check(g.point == START, "restart discards a queued flick")
	_stick(Vector2.ZERO)
	_charge(0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	_stick(Vector2.LEFT)
	_tap(JOY_BUTTON_B)
	_advance(30)
	_check(g.point == START and rig.line == null, "cancel discards a queued lean")
	_stick(Vector2.ZERO)
	_rt(false)


func _hop_cable() -> void:
	_start(Vector2(56, 0))
	_aim(Vector2(0, 0))
	_rt(true)
	_rt(false)
	_check(rig.charging(), "resting anchor at full reach")
	_stick(Vector2(0, -1))
	_advance(28)
	_stick(Vector2.ZERO)
	_check(rig.charging() and rig.line.route.length > 56, "hop pays out past ordinary range")
	_check(
		absf(rig.deployed_limit() - 56 - g.hop_distance) < 0.002, "limit follows exact displacement"
	)
	_check(absf(rig.line.rest - rig.line.route.length) < 0.002, "payout cannot snap back")
	_check(not rig.can_reach(rig.line.anchor), "payout cannot increase new shot reach")
	_stick(Vector2(0, 1))
	_advance(30)
	_stick(Vector2.ZERO)
	_check(absf(rig.deployed_limit() - 56) < 0.002, "return takes excess back up")
	_tap(JOY_BUTTON_B)
	_check(rig.deployed_limit() == rig.max_anchor_distance, "payout ends on detach")
	_start(Vector2(10, 58), Vector2(12, 0))
	_aim(Vector2(10, 100))
	_rt(true)
	_stick(Vector2(-1, 0))
	_advance(1)
	var v: Vector2 = g.velocity
	var preview: PackedVector2Array = rig.preview().points
	var payout: float = rig.line.payout
	_check(rig.line.reeling and g.hopping(), "can hop while actively winding")
	_check(v == g.velocity and g.hopping(), "hop preview stays private")
	_advance(4)
	_check(g.point.distance_to(preview[1]) < 0.001, "reeled hop matches preview")
	_check(rig.line.payout > payout, "moving outward while reeling pays out")
	_rt(false)
	_tap(JOY_BUTTON_B)
	_check(g.hopping() and rig.line == null, "cut leaves hop active")
	_advance(30)
	_stick(Vector2.ZERO)
	_start(Vector2(24, 0), Vector2(8, 0))
	_button(JOY_BUTTON_RIGHT_SHOULDER)
	_advance(18)
	_stick(Vector2.LEFT)
	_advance(3)
	_check(g.hopping() and rig.side_active() and rig.line.payout > 0, "hop on a held side pull")
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	_advance(28)
	_stick(Vector2.ZERO)
	_start(Vector2(34, 13))
	var anchor := Vector3(13, lab.eye_height, 0)
	rig.catch_at(anchor)
	var length: float = rig.line.route.length
	rig.max_anchor_distance = length
	_stick(Vector2(0, 1))
	_advance(25)
	_stick(Vector2.ZERO)
	_check(rig.swinging() and not rig.line.route.bends.is_empty(), "hop maintains existing wrap")
	_check(
		absf(rig.deployed_limit() - rig.line.route.length) < 0.001,
		"extra length follows routed distance"
	)
	g.point.x += 0.1
	var before := Vector2(2, 1)
	g.velocity = before
	rig.advance(0, 0)
	_check(rig.line == null and before == g.velocity, "ordinary overrun still releases cleanly")
	rig.max_anchor_distance = 56.0


func _hop_launch() -> void:
	_charge(0)
	var anchor: Vector3 = rig.line.anchor
	var original: Vector2 = g.point
	_axis(JOY_AXIS_LEFT_X, -0.4)
	_advance(3)
	_axis(JOY_AXIS_LEFT_X, -1.0)
	_advance(7)
	_advance(28)
	_check(g.point.distance_to(original) > 1.6 and rig.charging(), "hop while charging")
	_check(rig.line.anchor == anchor and rig.line.tension == 1, "charge and anchor survive hop")
	_check(rig.line.offset_degrees == 0, "default hop doesn't adjust heading")
	_stick(Vector2.ZERO)
	_rt(false)
	_tap(JOY_BUTTON_A)
	var heading: Vector2 = rig.line.heading
	_axis(JOY_AXIS_LEFT_X, 1)
	_advance(1)
	_check(rig.launching() and g.hopping(), "hop during powered launch")
	var guide: Vector2 = rig.preview().points[-1]
	_stick(Vector2.ZERO)
	_finish_pull()
	_check(absf(heading.angle_to(g.velocity)) < 0.0001, "powered hop preserves heading")
	_check(absf(heading.cross(g.point - original)) < 0.3, "opposite hops roughly cancel")
	_check(g.forecast(g.velocity).distance_to(guide) < 0.02, "powered hop guide agrees")
	_charge(0.0)
	_axis(JOY_AXIS_LEFT_X, -1)
	_advance(5)
	_check(g.hopping() and rig.charging(), "flick while charging needs no click")
	_advance(24)
	_rt(false)
	_advance(260)
	_tap(JOY_BUTTON_A)
	_check(rig.charging() and g.at_rest() and rig.line.tension == 0, "empty launch retains line")
	_rt(true)
	_advance(80)
	_tap(JOY_BUTTON_A)
	_check(rig.launching(), "launch with trigger held")
	_finish_pull()
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.7)
	_check(rig.line == null, "held trigger does not regrapple")
	_stick(Vector2.ZERO)
	_rt(false)


func _hop_touch() -> void:
	_start()
	var input = lab.controls
	var center: Vector2 = input.touch_rect(input.Pad.HOP, root.get_visible_rect().size).get_center()
	var press := InputEventScreenTouch.new()
	press.index = 6
	press.position = center
	press.pressed = true
	root.push_input(press, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 6
	drag.position = center + Vector2(-32, -32)
	root.push_input(drag, true)
	_advance(32)
	drag.position = center + Vector2(60, 30)
	root.push_input(drag, true)
	press.pressed = false
	root.push_input(press, true)
	_advance(32)
	var expected: Vector2 = START + Vector2(1, -1).normalized() * g.hop_distance
	_check(g.point.distance_to(expected) < 0.001, "one diagonal hop per touch swipe")
	_check(input.angles == Vector2.ZERO, "swipe never takes over camera")


func _run_stats() -> void:
	_charge(0)
	_check(lab.pace.peak == 0 and lab.pace.average == 0, "exclude launch preview")
	_tap(JOY_BUTTON_A)
	_finish_pull()
	_check(lab.pace.peak > 0, "count actual launch")
	_start(START, Vector2(45, 0))
	_advance(1)
	var fast: float = g.velocity.length()
	g.velocity = Vector2(-20, 0)
	lab._physics_process(2 * DT)
	var w: float = lab.pace.travel_scale(45)
	var expected: float = (fast * w + 2 * g.velocity.length()) / (w + 2)
	g.velocity = Vector2.ZERO
	_advance(120)
	_check(is_equal_approx(lab.pace.peak, fast), "preserve peak after slowing")
	_check(is_equal_approx(lab.pace.average, expected), "time-weighted speed excludes idle")
	_tap(JOY_BUTTON_Y)
	_check(lab.pace.peak == 0 and lab.pace.average == 0, "restart clears run stats")
