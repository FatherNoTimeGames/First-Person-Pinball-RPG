extends "res://tests/single_grapple.gd"
## A short controller route through the normal arena. No changes to speed or targets.
var guide


func _run() -> void:
	lab = LAB.instantiate()
	root.add_child(lab)
	lab.set_physics_process(false)
	rig = lab.sling
	g = lab.glide
	guide = lab.tutorial
	guide._remember = false
	if not guide.active:
		guide.toggle()
	_route()
	_replay()
	print("Tutorial  |  %d checks  |  %d failures" % [checks, failures])
	await create_timer(0.7).timeout
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func _floor_launch() -> void:
	lab.controls.angles = Vector2(-rad_to_deg(atan2(lab.eye_height, guide.floor_distance)), 0)
	lab._place_view()
	_rt(true)
	_advance(205)
	_check(rig.charging() and rig.line.tension >= 0.99, "floor marker permits full load")
	_tap(JOY_BUTTON_A)
	_rt(false)
	_finish_pull()


func _route() -> void:
	_check(guide.active and guide.done.is_empty(), "start on the floor instruction")
	_tap(JOY_BUTTON_RIGHT_SHOULDER)
	_tap(JOY_BUTTON_X)
	_tap(JOY_BUTTON_B)
	_check(guide.done.is_empty(), "empty inputs do not count")
	_floor_launch()
	_check(guide.done.size() == 1 and g.velocity.x > 10, "first launch begins a useful glide")
	_stick(Vector2.LEFT)
	_advance(30)
	_stick(Vector2.ZERO)
	_check(guide.done.has(guide.Goal.HOP), "hop counts out of order")
	_tap(JOY_BUTTON_RIGHT_SHOULDER)
	_check(guide.done.has(guide.Goal.PULL), "successful tap counts")
	_tap(JOY_BUTTON_LEFT_SHOULDER)
	_check(guide.done.size() == 3, "side pulls cannot complete the aimed carve")
	lab.controls.angles = Vector2(-10, 42)
	lab._place_view()
	_rt(true)
	_advance(12)
	_rt(false)
	_check(rig.swinging() and guide.done.size() == 3, "pausing a reel keeps the carve open")
	_tap(JOY_BUTTON_B)
	_check(guide.done.has(guide.Goal.CARVE), "cut completes the turn")
	_tap(JOY_BUTTON_Y)
	_check(guide.done.size() == 4 and g.at_rest(), "retry preserves training")
	_floor_launch()
	_aim(lab.targets.live.bodies[0].point)
	_rt(true)
	_rt(false)
	_check(rig.enemy_line != null and guide.active, "catch waits for a deliberate release")
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	_advance(8)
	_check("Steer" in guide.tip()[0], "LT gives steering guidance")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	_tap(JOY_BUTTON_X)
	_check(not guide.active and guide.done.size() == 5, "X finishes the lesson")
	_check(not g.at_rest() and guide.tip()[0] == "Free practice", "finish leaves glide intact")


func _replay() -> void:
	_tap(JOY_BUTTON_START)
	_check(guide.active and guide.done.is_empty() and g.at_rest(), "Menu replays from start")
	_floor_launch()
	var speed = g.velocity
	_key(KEY_T, true)
	_key(KEY_T, false)
	_check(not guide.active and speed == g.velocity, "skipping preserves glide")
	_key(KEY_T, true)
	_key(KEY_T, false)
	_check("mouse" in guide.tip()[1], "keyboard replay adapts prompts")
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = lab.controls.tutorial_button(root.get_visible_rect().size).get_center()
		event.index = 2
		event.pressed = down
		root.push_input(event, true)
	_check(not guide.active and lab.controls.fingers.is_empty(), "touch skip consumes the tap")
