extends SceneTree
## Live controls, reach, temporary tangency and winding tests.
const LAB := preload("res://room/launch_lab.tscn")
const FloorPlane = preload("res://player/floor_plane.gd")
const Route = preload("res://player/cable_route.gd")
const Field = preload("res://room/bumper_field.gd")
const DT := 1.0 / 120.0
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
	if lab.impacts == 1:
		first = g.point


func _run() -> void:
	lab = LAB.instantiate()
	root.add_child(lab)
	lab.set_physics_process(false)
	rig = lab.sling
	g = lab.glide
	g.bounced.connect(_record)
	_check(lab.chamber.dimensions == Vector3(84, 18, 156), "larger floor")
	_check(g.field.centers.size() == 12, "six pairs")
	_inputs()
	_flight()
	_reach()
	_wrap()
	_bounce()
	_launch()
	print("Phase 2.2  |  %d checks  |  %d failures" % [checks, failures])
	await create_timer(0.6).timeout
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func _start(at := Vector2(3, 0), velocity := Vector2.ZERO) -> void:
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


func _button(code: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code
		event.pressed = down
		_send(event)


func _trigger(index: int, down: bool) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = 4 + index
	e.axis_value = 1.0 if down else 0.0
	_send(e)


func _tap(i: int) -> void:
	_trigger(i, true)
	_trigger(i, false)


func _load() -> void:
	for i in 2:
		_aim(Vector2(24, -13 if i == 0 else 13))
		_tap(i)
	for i in 2:
		_trigger(i, true)


func _advance(ticks: int) -> void:
	for tick in ticks:
		lab._physics_process(DT)


func _inputs() -> void:
	_start()
	_load()
	lab._physics_process(rig.hold_seconds)
	var previous := 0.0
	var gain := 1.0
	for i in 4:
		lab._physics_process(rig.full_load_seconds / 4)
		var value: float = rig.lines[0].tension
		_check(value > previous and value - previous < gain, "slowing charge %d" % i)
		gain = value - previous
		previous = value
	_check(is_equal_approx(previous, 1.0), "finite full charge")
	_trigger(1, false)
	_advance(50)
	_check(lab.pull == null and rig.braced(), "one release does not launch")
	var expected = rig.solution()
	_trigger(0, false)
	_check(lab.pull == expected, "last release launches without another tap")
	_start(Vector2(12, 0))
	_load()
	_advance(77)
	var angle: Vector2 = lab.controls.angles
	_button(JOY_BUTTON_B)
	_trigger(0, false)
	_trigger(1, false)
	_advance(40)
	_check(not rig.lines[0].attached and not rig.lines[1].attached, "B clears both")
	_check(
		lab.at_rest() and g.point == Vector2(12, 0) and lab.controls.angles == angle,
		"in-place reset"
	)
	_load()
	_advance(70)
	_trigger(0, false)
	var frozen: float = rig.lines[0].tension
	_advance(24)
	_check(rig.lines[0].tension == frozen and rig.lines[1].tension > frozen, "asymmetric load")
	lab.controls._clear()
	_trigger(1, false)
	_check(lab.at_rest(), "interrupted hold never launches")
	_button(JOY_BUTTON_X)
	_check(not rig.lines[0].attached and rig.lines[1].attached, "X replaces left at rest")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_B
	key.pressed = true
	_send(key)
	key = key.duplicate()
	key.pressed = false
	_send(key)
	_check(not rig.lines[1].attached, "keyboard B")
	_start()
	for i in 2:
		_aim(Vector2(24, -13 if i == 0 else 13))
		_trigger(i, true)
	_advance(90)
	_trigger(0, false)
	_trigger(1, false)
	_check(lab.pull != null, "sustained firing pair can load and launch")


func _flight() -> void:
	_start(Vector2(24, 0), Vector2(18, 0))
	for i in 2:
		_aim(Vector2(24, -13 if i == 0 else 13))
		_tap(i)
	_tap(1)
	_check(rig.lines[1].attached, "trigger tap never cuts")
	_trigger(1, true)
	_advance(34)
	_check(rig.lines[1].reeling, "held trigger reels")
	var v: Vector2 = g.velocity
	_button(JOY_BUTTON_B)
	_trigger(1, false)
	_check(rig.lines[0].attached and not rig.lines[1].attached, "B only cuts right in flight")
	_button(JOY_BUTTON_X)
	_check(not rig.swinging() and g.velocity == v, "X cuts left without speed change")
	_tap(0)
	var touch := InputEventScreenTouch.new()
	touch.index = 3
	touch.position = lab.controls.retract_pad(0, root.get_visible_rect().size).get_center()
	for down in [true, false]:
		touch.pressed = down
		lab.controls._input(touch)
	_check(not rig.swinging(), "touch cut")
	_button(JOY_BUTTON_Y)
	_check(g.point == lab.start and lab.at_rest(), "Y still restarts")


func _reach() -> void:
	_start()
	_aim(Vector2(156, 0))
	_check(not lab.aim_point().is_finite(), "far wall invalid at rest")
	_tap(0)
	_check(not rig.lines[0].attached, "invalid target stays free")
	_aim(Vector2(24, 13))
	_check(lab.aim_point().is_finite(), "near surface viable")
	_check(rig.can_reach(rig.origin + Vector3.FORWARD * 56), "exact limit is viable")
	_check(not rig.can_reach(rig.origin + Vector3(0, 8, -56)), "reach includes height")
	_start(Vector2(55.9, 0), Vector2(24, 0))
	_aim(Vector2(156, 0))
	_check(not lab.aim_point().is_finite(), "same limit in motion")
	_aim(Vector2.ZERO)
	_tap(0)
	_aim(Vector2(50, 20))
	_tap(1)
	var arc: PackedVector2Array = lab.swing.forecast(g, rig)
	_check(rig.lines[0].attached and rig.lines[1].attached, "preview break is private")
	_advance(4)
	_check(not rig.lines[0].attached and rig.lines[1].attached, "only overlong line breaks")
	_check(g.point.distance_to(arc[1]) < 0.001, "forecast simulates cutoff")
	# The direct span fits. The curved route costs more than the available cable.
	_start(Vector2(14, 13), Vector2(1, 0))
	rig.set_flight(true)
	rig.press(0, Vector3(13, 1.65, -4))
	rig.release(0)
	rig.max_anchor_distance = 30.1
	g.point = Vector2(34, 13)
	lab.swing.advance(g, rig, DT)
	_check(not rig.swinging(), "arc length counts toward limit")
	rig.max_anchor_distance = 56

	# At 34.1 m the straight chord is slack. The extra length around the bumper
	# must actually pull toward the tangent in both the forecast and live motion.
	_start(Vector2(14, 13), Vector2(1, 0))
	_aim(Vector2(0, 13))
	_tap(0)
	rig.lines[0].rest_length = 34.1
	g.point = Vector2(34, 13)
	lab._place_view()
	arc = lab.swing.forecast(g, rig)
	_check(rig.lines[0].route.bends.is_empty(), "forecast leaves live bends untouched")
	_advance(4)
	_check(rig.lines[0].tension > 0.0 and g.velocity.y < 0.0, "wrapped span creates sideways pull")
	_check(g.point.distance_to(arc[1]) < 0.001, "taut bend preview")
	_trigger(0, true)
	_advance(40)
	_check(rig.lines[0].rest_length < 34.1 and rig.lines[0].route.length <= 56, "reel across bend")
	_trigger(0, false)


func _wrap() -> void:
	var route := Route.new()
	var pairs := PackedVector2Array([Vector2(24, 13), Vector2(34, 13)])
	var field := Field.new(pairs, Vector3(84, 18, 156), 2.5, 3.2)
	var anchor := Vector3(13, 1.65, -14)
	for side in [-1, 1]:
		var distance := 0.0
		for j in range(-80, 31):
			var eye := Vector3(13 + side * j * 0.1, 1.65, -40)
			route.update(anchor, eye, field)
			_check(distance == 0.0 or absf(route.length - distance) < 0.101, "continuous wrap")
			distance = route.length
		_check(route.bends.size() == 2 and route.length > 28.5, "two live bends")
		_check(
			absf(FloorPlane.project(route.lead).distance_to(Vector2(34, 13)) - 2.5) < 0.001,
			"last contact leads"
		)
		var lead: Vector2 = FloorPlane.project(route.lead)
		_check(absf((lead - Vector2(34, 13)).dot(route.inward)) < 0.001, "tangent pull")
		for j in range(30, -81, -1):
			route.update(anchor, Vector3(13 + side * j * 0.1, 1.65, -40), field)
			if j == -40:
				_check(route.bends.size() == 1, "one guide unwinds")
		_check(
			route.bends.is_empty() and route.lead.is_equal_approx(anchor), "original latch restored"
		)
	route.update(Vector3(13, 18, -14), Vector3(13, 1.65, -31), field)
	_check(route.bends.is_empty(), "high cable clears low bumpers")
	route.update(Vector3(13, 3.2, -24), Vector3(13, 1.65, -32), field)
	_check(route.lead.distance_to(Vector3(13, 3.2, -26.5)) < 0.001, "top latch runs over rim")

	route.update(
		Vector3(13, 5.0, -14),
		Vector3(13, 1.4, -34),
		Field.new(PackedVector2Array([Vector2(24, 13)]), Vector3(84, 18, 156), 2.5, 3.2)
	)
	_check(route.lead.distance_to(Vector3(13, 3.2, -26.5)) < 0.001, "high latch rides cap")
	route.update(Vector3(13, 5.0, -14), Vector3(13, 1.4, -48), field)
	_check(route.lead.is_finite(), "high anchor stays finite")


func _bounce() -> void:
	_start(Vector2(15, 4), Vector2(21, 0).rotated(deg_to_rad(35)))
	_aim(Vector2(24, 13))
	_tap(1)
	var original: Vector3 = rig.lines[1].anchor
	var forecast: PackedVector2Array = lab.swing.forecast(g, rig)
	_advance(70)
	var route = rig.lines[1].route
	_check(
		lab.impacts == 1 and first.distance_to(forecast[-1]) < 0.001,
		"forecast through wrap to bounce"
	)
	_check(
		route.bends.size() == 1 and route.lead.distance_to(original) > 0.1,
		"temporary pivot on rebound"
	)
	var contact: Vector3 = route.lead
	_advance(8)
	_check(route.lead.distance_to(contact) > 0.01, "contact moves along surface")
	_advance(25)
	_check(
		route.bends.is_empty() and route.lead.is_equal_approx(original) and rig.lines[1].attached,
		"reversal unwinds without detaching"
	)


func _launch() -> void:
	for side in [-1, 1]:
		_start()
		_aim(Vector2(15, 42 * side))
		_tap(0)
		_aim(Vector2(39, -42 * side))
		_tap(1)
		_trigger(0, true)
		_trigger(1, true)
		_advance(230)
		var end: Vector2 = lab.forecast()
		_trigger(0, false)
		_trigger(1, false)
		_advance(1100)
		_check(
			(
				first.distance_to(end) < 0.005
				and first.y * side > 10
				and absf(first.x - 155.55) < 0.01
			),
			"03 / 07 opening"
		)
