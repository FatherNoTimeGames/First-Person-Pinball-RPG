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
	_check(not InputMap.has_action("grapple_left"), "unused left grapple removed")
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
	_dash()
	_alternatives()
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
	_axis(JOY_AXIS_LEFT_X, lean)
	_rt(true)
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
	_check(rig.line == null, "LT cannot fire")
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
	_check(rig.swinging() and g.at_rest(), "short press retains the anchor")
	_rt(true)
	_advance(45)
	lab.controls._clear()
	_rt(false)
	_check(rig.line == null and g.at_rest(), "focus loss cannot launch")
	var straight := (TARGET - START).normalized()
	var neutral := 0.0
	for lean in [0.0, -1.0, 1.0, 0.6]:
		_charge(lean)
		var preview: Dictionary = rig.preview(lab.controls.lean)
		var endpoint: Vector2 = preview.points[-1]
		var length: float = rig.line.route.length
		_check(g.at_rest() and rig.charging(), "preview is private")
		_rt(false)
		_check(rig.launching(), "RT release powers the launch")
		_finish_pull()
		var turn := straight.angle_to(g.velocity)
		if lean == 0.0:
			neutral = g.velocity.length()
			_check(absf(turn) < 0.001, "neutral follows anchor")
			_check(absf(neutral - sqrt(12.0 * length)) < 0.05, "elastic work")
		else:
			_check(turn * lean > 0.04, "analog steering changes exit heading")
		_check(absf(preview.speed - g.velocity.length()) < 0.04, "preview speed")
		_check(lab.corrections._shift == Vector2.ZERO, "held steer cannot become a dash")
		for i in 1000:
			if first.is_finite() or g.at_rest():
				break
			_advance(1)
		var actual: Vector2 = first if first.is_finite() else g.point
		_check(actual.distance_to(endpoint) < 0.05, "first collision or stop matches guide")
		_check(is_equal_approx(lab.view.position.y, lab.eye_height), "horizontal floor")
	_charge(0, 60)
	_check(rig.preview(0).speed < neutral, "partial charge reduces speed")
	_rt(false)
	_advance(15)
	_axis(JOY_AXIS_LEFT_X, -1)
	_finish_pull()
	_check(straight.angle_to(g.velocity) < -0.06, "steering after release still works")
	_tap(JOY_BUTTON_Y)
	_check(g.point == START and g.at_rest() and rig.line == null, "Y resets room")
	_start(Vector2(70, 0))
	lab.controls.angles.x = -8
	_rt(true)
	_advance(200)
	var near: float = rig.preview(0).speed
	_check(is_zero_approx(rig.line.anchor.y), "floor anchor")
	_tap(JOY_BUTTON_B)
	_rt(false)
	lab.controls.angles.x = -3
	_rt(true)
	_advance(200)
	_check(rig.preview(0).speed > near, "longer floor cable at equal charge")
	_rt(false)
	_finish_pull()
	_check(g.velocity.x > 0, "relaunch away from spawn")


func _reel() -> void:
	_start(Vector2(10, 0), Vector2(0, 20))
	_aim(Vector2(10, 42))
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
	_start(Vector2(10, 0), Vector2(18, 0))
	_aim(Vector2(10, 42))
	_rt(true)
	var arc: PackedVector2Array = rig.preview(0).points
	_advance(4)
	_check(g.point.distance_to(arc[1]) < 0.001, "moving preview includes reel")
	_rt(false)
	_advance(28)
	_check(g.velocity.y > 0 and rig.swinging(), "carve survives trigger release")
	lab.controls._clear()
	_check(rig.swinging() and not rig.line.reeling, "interruption stops winch without cutting")
	_start(Vector2(10, 0), Vector2(0.07, 0))
	_aim(Vector2(10, 42))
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
	var arc: PackedVector2Array = rig.preview(0).points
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


func _dash() -> void:
	_start(START, Vector2(20, 0))
	_aim(Vector2(0, 0))
	_axis(JOY_AXIS_LEFT_X, 1)
	_advance(50)
	_check(absf(g.point.y - lab.corrections.dash_distance) < 0.001, "one travel-relative dash")
	_check(g.velocity.y == 0 and g.velocity.x > 18, "dash does not rotate or brake")
	_axis(JOY_AXIS_LEFT_X, 0)
	_axis(JOY_AXIS_LEFT_X, -1)
	_advance(25)
	_check(absf(g.point.y) < 0.001, "center rearms opposite dash")
	_axis(JOY_AXIS_LEFT_X, 0)
	_start(Vector2(10, 41), Vector2(12, 0))
	_axis(JOY_AXIS_LEFT_X, 1)
	_advance(30)
	_check(g.point.y <= g.bounds.end.y and g.velocity.y == 0, "wall clips dash")
	_axis(JOY_AXIS_LEFT_X, 0)
	_start(Vector2(24, 9.5), Vector2(3, 0))
	_axis(JOY_AXIS_LEFT_X, 1)
	_advance(24)
	_check(g.point.distance_to(TARGET) >= 2.949, "dash sweeps bumper")
	_axis(JOY_AXIS_LEFT_X, 0)


func _alternatives() -> void:
	_start()
	_aim(TARGET)
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = down
		_send(event)
		_advance(50)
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
		_advance(50)
	_check(not g.at_rest(), "touch launch")
	_start(START, Vector2(18, 0))
	for key in [KEY_LEFT, KEY_C]:
		for down in [true, false]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			event.pressed = down
			_send(event)
		_advance(20)
	_check(g.point.y < -1 and g.velocity.y > 1, "keyboard strafe and side pull")
	_charge(0.4)
	_rt(false)
	_finish_pull()
	_axis(JOY_AXIS_LEFT_X, 1)
	_check(lab.corrections._shift == Vector2.ZERO, "partial launch lean needs a fresh flick")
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
