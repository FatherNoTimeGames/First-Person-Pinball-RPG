extends "res://tests/single_grapple.gd"
## Reuse the production-scene input helpers to exercise both cables together.


func _run() -> void:
	lab = LAB.instantiate()
	root.add_child(lab)
	lab.set_physics_process(false)
	rig = lab.sling
	g = lab.glide
	_handoff()
	_tow_inputs()
	_opposing_pulls()
	_launch_with_tow()
	_fast_throw()
	print("Handoff  |  %d checks  |  %d failures" % [checks, failures])
	await create_timer(0.7).timeout
	lab.queue_free()
	await process_frame
	quit(1 if failures else 0)


func _catch_enemy(id := 0, point := Vector2(60, 15)) -> void:
	_start(Vector2(60, 0), Vector2(20, 0))
	lab.targets.live.bodies[id].point = point
	_aim(point)
	_rt(true)
	_check(rig.enemy_line != null and rig.line == null, "RT catch frees movement line")
	_check(lab.controls.towing and not rig.enemy_line.reeling, "hands off without reeling")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.91)
	_check(rig.line == null, "held RT cannot fire twice")
	_rt(false)


func _movement_shot() -> void:
	lab.controls.angles = Vector2(-6, 0)
	lab._place_view()
	_rt(true)
	_check(rig.line != null and rig.line.target == -1 and rig.line.reeling, "next RT gets scenery")


func _handoff() -> void:
	_catch_enemy()
	var tow = rig.enemy_line
	_check(lab.lock.enemy < 0, "handing off clears enemy lock")
	var start_yaw: float = lab.controls.angles.y
	lab.controls._look(Vector2(50, 0))
	_advance(1)
	_check(
		is_equal_approx(lab.controls.angles.y, start_yaw - 50), "passive catch permits free look"
	)
	_aim(lab.targets.live.bodies[1].point)
	lab.aim_point()
	_check(lab.lock.enemy < 0, "towed enemy cannot be replaced by a second one")
	_movement_shot()
	var move = rig.line
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	_check(tow.reeling and move.reeling, "both winches can run")
	_advance(4)
	_rt(false)
	_check(tow.reeling and not move.reeling, "RT release leaves LT active")
	_rt(true)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	_check(not tow.reeling and move.reeling, "LT release leaves RT active")
	_tap(JOY_BUTTON_B)
	_rt(false)
	_check(rig.line == null and rig.enemy_line == tow, "B cuts only movement")
	_movement_shot()
	move = rig.line
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	var v: Vector2 = g.velocity
	var other: Vector2 = lab.targets.live.bodies[0].velocity
	_tap(JOY_BUTTON_X)
	_check(rig.enemy_line == null and rig.line == move and move.reeling, "X keeps RT running")
	_check(v == g.velocity and other == lab.targets.live.bodies[0].velocity, "X adds no impulse")
	_check(lab.pace.scale == 1 and not lab.controls.towing, "X ends catch slow time")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.8)
	_rt(false)
	_check(not move.reeling, "held LT cannot take over on drop")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	for side in [-1, 1]:
		var button := JOY_BUTTON_LEFT_SHOULDER if side == -1 else JOY_BUTTON_RIGHT_SHOULDER
		_catch_enemy()
		tow = rig.enemy_line
		_axis(JOY_AXIS_TRIGGER_LEFT, 1)
		_tap(button)
		_check(g.velocity.y * side > 4 and rig.enemy_line == tow, "tap while towing")
		_movement_shot()
		_button(button)
		_advance(20)
		_check(rig.side_active() and rig.line.target == -1, "held bumper replaces movement")
		_check(rig.enemy_line == tow and tow.reeling, "held bumper retains LT")
		_button(button, false)
		_check(rig.line == null and rig.enemy_line == tow, "end side carve with tow intact")
		_rt(false)
		_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	_catch_enemy()
	_movement_shot()
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	lab.controls._clear()
	_check(not rig.enemy_line.reeling and not rig.line.reeling, "focus loss stops both motors")
	tow = rig.enemy_line
	rig.max_anchor_distance = 15
	rig.advance(0, 0)
	_check(rig.line == null and rig.enemy_line == tow, "scenery overrun leaves enemy")
	rig.max_anchor_distance = 56
	_movement_shot()
	lab.targets.live.bodies[0].point.y = 62
	rig.advance(0, 0)
	_check(
		rig.line != null and rig.enemy_line == null and not lab.controls.towing,
		"enemy overrun leaves RT"
	)
	_rt(false)
	_catch_enemy()
	_movement_shot()
	g.velocity = Vector2(1, 0)
	_stick(Vector2(-1, -1))
	_advance(5)
	_check(rig.line.payout > 0 and rig.enemy_line.payout > 0, "hop extends both independently")
	_tap(JOY_BUTTON_Y)
	_check(
		rig.line == null and rig.enemy_line == null and not lab.controls.towing, "reset clears both"
	)
	_rt(false)


func _tow_inputs() -> void:
	var input = lab.controls
	for device in [input.Device.PAD, input.Device.DESKTOP, input.Device.TOUCH]:
		_start(START, Vector2(20, 0))
		_aim(lab.targets.live.bodies[0].point)
		match device:
			input.Device.PAD:
				_axis(JOY_AXIS_TRIGGER_LEFT, 1)
			input.Device.DESKTOP:
				_key(KEY_E, true)
				_key(KEY_E, false)
				_key(KEY_Q, true)
			input.Device.TOUCH:
				_touch_action(input.Pad.GRAPPLE, true, 0)
				_touch_action(input.Pad.GRAPPLE, false, 0)
				_touch_action(input.Pad.REEL, true, 1)
		_check(rig.enemy_line != null and rig.enemy_line.reeling, "direct reel on each device")
		match device:
			input.Device.PAD:
				_axis(JOY_AXIS_TRIGGER_LEFT, 0)
				_tap(JOY_BUTTON_X)
			input.Device.DESKTOP:
				_key(KEY_Q, false)
				_key(KEY_X, true)
				_key(KEY_X, false)
			input.Device.TOUCH:
				_touch_action(input.Pad.REEL, false, 1)
				_touch_action(input.Pad.DROP, true, 2)
				_touch_action(input.Pad.DROP, false, 2)
		_check(rig.enemy_line == null and not input.towing, "drop on each device")


func _opposing_pulls() -> void:
	var speed := Vector2.ZERO
	var lowest := Vector2(20, 20)
	var scale: float = lab.pace.catch_scale
	lab.pace.catch_scale = 1
	for i in 2:
		_catch_enemy(i, Vector2(45, 0))
		_movement_shot()
		_axis(JOY_AXIS_TRIGGER_LEFT, 1)
		_advance(1)
		var preview: Dictionary = rig.preview()
		_advance(4)
		_check(preview.points[1].distance_to(g.point) < 0.01, "combined arc matches live")
		for tick in 55:
			_advance(1)
			lowest[i] = minf(lowest[i], g.velocity.x)
		_check(rig.line.reeling and rig.enemy_line.reeling, "contest leaves both cables powered")
		speed[i] = g.velocity.x
		_rt(false)
		_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	lab.pace.catch_scale = scale
	print("Opposing winches at 0.5 s  |  LIGHT %.2f m/s  |  HEAVY %.2f m/s" % [speed.x, speed.y])
	_check(
		lowest.x > 10 and lowest.y < 0 and speed.y < 0.25 * speed.x,
		"heavy can overpower the forward reel"
	)


func _launch_with_tow() -> void:
	_catch_enemy()
	var tow = rig.enemy_line
	g.velocity = Vector2.ZERO
	lab.controls.angles = Vector2(-6, 0)
	lab._place_view()
	_rt(true)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	_stick(Vector2.RIGHT)
	_advance(70)
	_check(
		rig.charging() and rig.line.offset_degrees > 0 and not tow.reeling,
		"windup owns LT steering"
	)
	_stick(Vector2.ZERO)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	_tap(JOY_BUTTON_A)
	_rt(false)
	_check(rig.launching() and rig.enemy_line == tow, "launch retains separate tow")
	_finish_pull()
	_axis(JOY_AXIS_TRIGGER_LEFT, 1)
	_check(tow.reeling and rig.enemy_line == tow, "LT works after launch")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	_tap(JOY_BUTTON_X)


func _fast_throw() -> void:
	# Replay the 24 degree setup with rate-limited aim. Set the approach speed only at the catch.
	_start()
	var light = lab.targets.live.bodies[0]
	var heavy = lab.targets.live.bodies[1]
	lab.controls.angles = Vector2(-rad_to_deg(atan2(lab.eye_height, 45)), -24)
	lab._place_view()
	_rt(true)
	_advance(198)
	_tap(JOY_BUTTON_A)
	_rt(false)
	var glide_ticks := 0
	for i in 300:
		if not rig.launching():
			glide_ticks += 1
			if glide_ticks > 36:
				break
		var delta: Vector2 = light.point - g.point
		var pitch := rad_to_deg(atan2(1.125 - lab.eye_height, delta.length()))
		var yaw: float = wrapf(lab.controls.angles.y + rad_to_deg(delta.angle()), -180, 180)
		var offset := Vector2(yaw, lab.controls.angles.x - pitch)
		lab.controls._look(offset.limit_length(lab.controls.degrees_per_second * DT))
		_advance(1)
	g.velocity = g.velocity.normalized() * 45
	_rt(true)
	_rt(false)
	_advance(35)
	_check(rig.enemy_line != null and lab.pace.aligned, "45 m/s release cue on LIGHT")
	_check(heavy.at_rest() and light.point.distance_to(heavy.point) > 5, "throw starts clear")
	_tap(JOY_BUTTON_X)
	for tick in 100:
		_advance(1)
		if not heavy.at_rest():
			break
	_check(
		(
			not heavy.at_rest()
			and heavy.point.distance_to(light.point) < 2.1
			and g.point.distance_to(heavy.point) > 5
		),
		"LIGHT struck HEAVY after X"
	)
