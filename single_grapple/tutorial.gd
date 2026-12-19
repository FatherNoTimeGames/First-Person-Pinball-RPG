extends "res://ui/instruments.gd"
## Observe successful actions in the real room. The guide never moves the player.
enum Goal { LAUNCH, PULL, HOP, CARVE, TOW }
const FINISHED := "user://tutorial-3-4.done"
const CYAN := Color("5cdfff")
const MINT := Color("62ffbe")
const AMBER := Color("ffb45d")
const PINK := Color("ff55c8")
@export_range(5, 24, 1) var floor_distance := 14.0
@export_range(1, 12, 0.25) var finish_seconds := 5.0
var active := false
var done := {}
var _remaining := 0.0
var _remember := false


func setup(room) -> void:
	lab = room
	_remember = DisplayServer.get_name() != "headless"
	active = not _remember or not FileAccess.file_exists(FINISHED)
	lab.controls.tutorial_requested.connect(toggle)
	lab.sling.launched.connect(_credit.bind(Goal.LAUNCH))
	lab.corrections.pulled.connect(_credit.bind(Goal.PULL))
	lab.glide.hopped.connect(_credit.bind(Goal.HOP))
	lab.movement_cut.connect(_credit.bind(Goal.CARVE))
	lab.enemy_released.connect(_credit.bind(Goal.TOW))


func _dismiss() -> void:
	active = false
	if _remember:
		var marker := FileAccess.open(FINISHED, FileAccess.WRITE)
		if marker:
			marker.store_line("Free practice")


func toggle() -> void:
	_remaining = 0.0
	if active:
		_dismiss()
	else:
		done.clear()
		active = true
		lab.reset_room()


func _credit(goal: Goal) -> void:
	if not active or done.has(goal):
		return
	done[goal] = true
	if done.size() == Goal.size():
		_dismiss()
		_remaining = finish_seconds


func _process(delta: float) -> void:
	_remaining = maxf(0, _remaining - delta)
	queue_redraw()


func _button(pad: String, desktop: String, touch: String) -> String:
	return [pad, desktop, touch][lab.controls.device]


func _launch_tip() -> Array:
	var rig = lab.sling
	var fire := _button("RT", "right mouse", "GRAPPLE")
	if rig.charging():
		return _charge_tip(fire)
	if rig.launching():
		return ["You’re moving", "You can look around without changing your glide.", MINT]
	if rig.line != null:
		return ["Launch again", "Hold %s to charge the line you already have." % fire, AMBER]
	if lab.hud.in_range:
		return ["The green sight is in range", "Hold %s to attach and build tension." % fire, MINT]
	return [
		"Aim at the floor ahead",
		(
			"%s to look down a little. Hold %s when the sight turns green."
			% [_button("Use the right stick", "Move the mouse", "Drag"), fire]
		),
		CYAN
	]


func _charge_tip(fire: String) -> Array:
	var rig = lab.sling
	var launch := _button("A", "Space", "LAUNCH")
	if lab.controls.left_owns():
		fire = "LT"
	if not lab.hud.can_launch:
		if rig.line.route.inward.length() < 0.1 or rig.line.tension >= 1.0:
			return [
				"Aim farther ahead",
				"Cancel with %s and choose a spot farther away." % _button("B", "B", "CUT"),
				AMBER
			]
		return ["Build tension", "Keep holding %s to stretch the cable." % fire, AMBER]
	return [
		"Launch along the green line",
		"Hold %s for more speed. Press %s to go." % [fire, launch],
		BEAM
	]


func tip() -> Array:
	var rig = lab.sling
	var fire := _button("RT", "right mouse", "GRAPPLE")
	var cut := _button("B", "B", "CUT")
	var drop := _button("X", "X", "DROP")
	if _remaining > 0:
		return [
			"Free practice",
			"Try a bumper turn while towing LIGHT. Drop it when the cue goes gold.",
			BEAM
		]
	if rig.launching() or rig.charging() or lab.glide.at_rest():
		return _launch_tip()
	if rig.enemy_line != null and not done.has(Goal.TOW):
		return _enemy_tip(fire, drop)
	if rig.side_active():
		return ["Feel the turn", "Release the side pull to coast along your new heading.", CYAN]
	if rig.swinging():
		return [
			"Carve on the amber cable",
			"Hold %s to tighten the turn. Press %s to cut and coast." % [fire, cut],
			AMBER
		]
	return _next_tip(fire)


func _enemy_tip(fire: String, drop: String) -> Array:
	if lab.sling.enemy_line.reeling:
		return [
			"Steer the magenta tether",
			"Look sideways to swing the enemy. Press %s to let it fly." % drop,
			PINK
		]
	if lab.controls.device == lab.controls.Device.TOUCH:
		return ["Enemy caught", "Hold REEL to pull it closer. Tap DROP to let it fly.", PINK]
	return [
		"Enemy caught",
		(
			"Hold %s to reel. %s still grabs scenery. Press %s to drop."
			% [_button("LT", "Q", "REEL"), fire, drop]
		),
		PINK
	]


func _next_tip(fire: String) -> Array:
	if not done.has(Goal.PULL):
		return [
			"Turn without aiming",
			(
				"Tap %s to bend your glide. Hold for a wider turn."
				% _button("LB or RB", "Z or C", "PULL L or R")
			),
			CYAN
		]
	if not done.has(Goal.HOP):
		return [
			"Hop across your path",
			(
				"%s to shift sideways without changing your heading."
				% _button("Flick the left stick", "Tap a left or right arrow", "Swipe the hop pad")
			),
			CYAN
		]
	if not done.has(Goal.CARVE):
		return [
			"Hook a surface as you glide",
			"Aim off to one side at the floor or a bumper. Press %s." % fire,
			AMBER
		]
	if not done.has(Goal.TOW):
		return [
			"Catch LIGHT or HEAVY while moving",
			(
				"Tap %s on an enemy. Use %s to restart near them."
				% [fire, _button("Y", "R", "the reset panel")]
			),
			PINK
		]
	return ["Launch from rest", "Let the glide slow down or reset to try a launch.", MINT]


func _floor_marker() -> void:
	if not lab.glide.at_rest() or lab.sling.line != null:
		return
	var point := FloorPlane.world_at(lab.start + Vector2.RIGHT * floor_distance, 0)
	if not _visible(point) or lab.glide.point.distance_to(lab.start) > 3:
		return
	var at: Vector2 = lab.view.unproject_position(point)
	if at.y < 145 or at.distance_to(size * 0.5) < 31:
		return
	for ink in [INK, CYAN]:
		for i in 4:
			var a := i * PI / 2
			draw_arc(at, 15, a + 0.2, a + 1.37, 12, ink, 6 if ink == INK else 2.5, true)
	draw_circle(at, 3, CYAN)
	_panel(at + Vector2(-42, 22), 84, 25, INK)
	_label("AIM HERE", at + Vector2(0, 40), 13, CYAN, true)


func _draw() -> void:
	if not lab or not lab.is_node_ready():
		return
	var button: Rect2 = lab.controls.tutorial_button(size)
	var key := _button("MENU   ", "T   ", "")
	if not active and _remaining <= 0:
		_panel(button.position, button.size.x, 33, INK)
		_label(key + "TUTORIAL", button.position + Vector2(74, 22), 13, SOFT, true)
		return
	var data := tip()
	var origin := Vector2(size.x * 0.5 - 306, 24)
	var color: Color = data[2]
	_panel(origin, 612, 113, INK)
	var count := done.size()
	_label("TRAINING    %02d / %02d" % [count, Goal.size()], origin + Vector2(22, 26), 14, color)
	_label(
		key + ("SKIP" if active else "REPLAY"), button.position + Vector2(74, 28), 13, SOFT, true
	)
	var title: String = data[0]
	var message: String = data[1]
	var px := 17
	while px > 13 and font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 572:
		px -= 1
	_label(title, origin + Vector2(22, 57), 23, CHALK)
	_label(message, origin + Vector2(22, 86), px, CHALK)
	for i in Goal.size():
		var bar := Rect2(origin + Vector2(22 + i * 115, 101), Vector2(108, 4))
		draw_rect(bar, color if i < count else Color("384d5d"))
	if active:
		_floor_marker()
