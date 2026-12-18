extends Control
## An overhead view stays visible even when both the exit and the anchors are behind the player.
const FloorPlane = preload("res://player/floor_plane.gd")
const INK := Color("0d1822ed")
const CHALK := Color("f2f8fb")
const SOFT := Color("b3c7d5")
const BEAM := Color("ceff67")
const ARC := Color("e6a8ff")
const LINES := [Color("55e5fb"), Color("ffb45d")]
@export_range(0.2, 1.0, 0.05) var map_opacity: float = 0.9
var lab
var announcement := ""
var fade := 0.0
var font := ThemeDB.fallback_font


func clear_notice() -> void:
	fade = 0.0


func notify(word: String) -> void:
	announcement = word
	fade = 0.50


func _process(delta: float) -> void:
	fade = maxf(0.0, fade - delta)
	queue_redraw()


func _label(word: String, p: Vector2, px: int, color: Color, centered := false) -> void:
	if centered:
		p.x -= 0.5 * font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, p.round(), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _panel(p: Vector2, w: float, h: float, fill: Color) -> void:
	draw_colored_polygon(
		PackedVector2Array(
			[
				p + Vector2(9, 0),
				p + Vector2(w, 0),
				p + Vector2(w, h - 9),
				p + Vector2(w - 9, h),
				p + Vector2(0, h),
				p + Vector2(0, 9)
			]
		),
		fill
	)


func _draw() -> void:
	if not lab or not lab.is_node_ready():
		return
	var motion = lab.glide
	var still: bool = lab.at_rest()
	var v: Vector2 = lab.sling.prediction() if still else motion.velocity
	var end: Vector2 = lab.forecast()
	var target: Vector3 = lab.aim_point()
	var show_path: bool = v.length() > motion.stop_speed
	var arc := PackedVector2Array()
	if lab.sling.swinging():
		if lab.swing.show_arc:
			arc = lab.swing.forecast(motion, lab.sling)
			_ground_path(arc, ARC, false)
		_ground_path(PackedVector2Array([motion.point, end]), BEAM, true)
	if still or lab.pull != null or lab.sling.swinging():
		for i in 2:
			var line = lab.sling.lines[i]
			if line.attached:
				_cable(i, line.route.lead)
	if show_path:
		_laser(end)
	_reticle(target.is_finite())
	_map(end, show_path, target, arc)
	_heading(v.length(), still)
	for i in 2:
		_line_meter(i, still)
	_prompt(still, target.is_finite(), v.length())
	if fade > 0.0:
		var alpha := minf(fade * 5.0, 1.0)
		var center := size * 0.5 + Vector2(0, -72)
		_panel(center - Vector2(67, 20), 134, 32, Color(INK, alpha * 0.84))
		_label(announcement, center + Vector2(0, 2), 14, Color(BEAM, alpha), true)


func _heading(speed: float, still: bool) -> void:
	var reset: String = ["Y   RESTART", "R   RESTART", "TAP TO RESTART"][lab.controls.device]
	_panel(Vector2(26, 24), 204, 68, INK)
	for x in [43, 50, 57]:
		draw_line(Vector2(x, 54), Vector2(x + 7, 38), BEAM, 4.0, true)
	_label("CARVE LAB  /  2.2", Vector2(77, 53), 15, CHALK)
	_label(reset, Vector2(44, 79), 13, SOFT)
	var origin := Vector2(size.x - 185, 250)
	_panel(origin, 159, 36, INK)
	var readout := "EXIT" if still else ("PULL" if lab.pull != null else "GLIDE")
	if lab.sling.swinging():
		readout = "CARVE"
		_swing_key()
	_label(readout, origin + Vector2(12, 23), 13, SOFT)
	_label("%04.1f" % speed, origin + Vector2(65, 25), 20, BEAM)
	_label("m/s", origin + Vector2(125, 23), 13, CHALK)


func _map(end: Vector2, show_path: bool, target: Vector3, arc: PackedVector2Array) -> void:
	var pos := Vector2(size.x - 185, 24)
	var dimensions: Vector3 = lab.chamber.dimensions
	var extent := Vector2(dimensions.x, dimensions.z)
	var factor := minf(132.0 / extent.x, 196.0 / extent.y)
	var center := pos + Vector2(79.5, 111)
	var box := Rect2(center - extent * factor * 0.5, extent * factor)
	var base := Vector2(center.x, box.end.y)
	var player: Vector2 = base + _overhead(lab.glide.point) * factor
	_panel(pos, 159, 222, Color(INK, map_opacity))
	draw_rect(box, Color("738896"), false, 1.5)
	draw_dashed_line(base, Vector2(base.x, box.position.y), Color("647989"), 1, 4)
	for point in lab.chamber.field.centers:
		var disc := base + _overhead(point) * factor
		var radius: float = lab.chamber.field.radius * factor
		draw_circle(disc, radius, Color("bc4244"), true, -1, true)
		draw_circle(disc, radius, Color("ffb2a5"), false, 1.0, true)
	for y in [box.position.y, box.end.y]:
		for i in 2:
			var x := center.x + (2 * i - 1) * box.size.x * 0.245
			var span := box.size.x * 0.132
			draw_line(Vector2(x - span, y), Vector2(x + span, y), LINES[i], 4)
	if (
		target.is_finite()
		and lab.pull == null
		and not (lab.sling.lines[0].attached and lab.sling.lines[1].attached)
	):
		var aim := base + _overhead(FloorPlane.project(target)) * factor
		draw_dashed_line(player, aim, Color(CHALK, 0.64), 1.2, 3.5)
		draw_circle(aim, 3.5, CHALK, false, 1.3, true)
	for i in 2:
		var line = lab.sling.lines[i]
		if line.attached:
			var anchor := base + _overhead(FloorPlane.project(line.anchor)) * factor
			var cable := PackedVector2Array()
			for point in line.route.map_path(line.anchor, lab.glide.point, lab.chamber.field):
				cable.append(base + _overhead(point) * factor)
			draw_polyline(cable, LINES[i], 1.7, true)
			draw_circle(anchor, 3.5, LINES[i], true, -1, true)
	if show_path:
		var endpoint := base + _overhead(end) * factor
		var route := PackedVector2Array([player])
		if lab.pull != null or lab.at_rest():
			var path = lab.pull if lab.pull != null else lab.sling.solution()
			var first := 0 if lab.pull == null else int(lab.pull_time / path.DT) + 1
			for i in range(first, path.positions.size(), 6):
				route.append(base + _overhead(path.positions[i]) * factor)
			route.append(base + _overhead(path.positions[-1]) * factor)
		route.append(endpoint)
		if arc.size() > 1:
			var trail := PackedVector2Array()
			for point in arc:
				trail.append(base + _overhead(point) * factor)
			draw_polyline(trail, ARC, 2.5, true)
			draw_circle(trail[-1], 3.0, ARC, true, -1, true)
		if lab.sling.swinging():
			draw_dashed_line(player, endpoint, BEAM, 2.0, 5.0)
		else:
			draw_polyline(route, BEAM, 2.3, true)
		draw_circle(endpoint, 4.5, BEAM, false, 1.7, true)
	var facing := _overhead(FloorPlane.project(-lab.view.basis.z)).normalized()
	var wing := facing.orthogonal() * 4.5
	draw_colored_polygon(
		PackedVector2Array([player + facing * 12, player + wing, player - wing]), CHALK
	)
	draw_circle(player, 5.4, INK, true, -1, true)
	draw_circle(player, 3.8, CHALK, true, -1, true)


func _overhead(point: Vector2) -> Vector2:
	return Vector2(point.y, -point.x)


func _reticle(valid: bool) -> void:
	var center := size * 0.5
	var tint := Color("62ffbe") if valid else Color("ff795f")
	if valid:
		draw_circle(center, 10, INK, false, 4, true)
		draw_circle(center, 10, tint, false, 2, true)
	for d in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
		var dir: Vector2 = d if valid else d.rotated(PI * 0.25)
		var inner := 10 if valid else 3
		draw_line(center + dir * inner, center + dir * 16, INK, 4.0, true)
		draw_line(center + dir * inner, center + dir * 16, tint, 2.0, true)
	draw_circle(center, 3.4, INK, true, -1, true)
	draw_circle(center, 1.9, tint, true, -1, true)


func _edge_point(world: Vector3) -> Vector2:
	# Work in camera space when behind the eye. Perspective would mirror the direction.
	var local: Vector3 = lab.view.to_local(world)
	var d := Vector2(local.x, -local.y)
	if d.length_squared() < 0.00001:
		d = Vector2.DOWN
	var limits := size * 0.5 - Vector2(48, 148)
	return size * 0.5 + d / maxf(absf(d.x) / limits.x, absf(d.y) / limits.y)


func _visible(point: Vector3) -> bool:
	return (
		not lab.view.is_position_behind(point)
		and Rect2(Vector2(24, 24), size - Vector2(48, 150)).has_point(
			lab.view.unproject_position(point)
		)
	)


func _cable(index: int, world: Vector3) -> void:
	var tint: Color = LINES[index]
	var visible_hit := _visible(world)
	var hit: Vector2 = lab.view.unproject_position(world) if visible_hit else _edge_point(world)
	var p := Vector2(0 if index == 0 else size.x, size.y * 0.83)
	draw_line(p, hit, INK, 5.0, true)
	draw_line(p, hit, tint, 2.5, true)
	if (hit - size * 0.5).length() < 23.0:
		var tag := hit + Vector2(-30 if index == 0 else 30, -20)
		draw_line(hit, tag, tint, 1.5, true)
		hit = tag
	draw_circle(hit, 10, INK, true, -1, true)
	draw_circle(hit, 10, tint, false, 2.5, true)
	_label("L" if index == 0 else "R", hit + Vector2(0, 5), 13, tint, true)


func _laser(end: Vector2) -> void:
	var world := FloorPlane.world_at(end, lab.eye_height)
	var in_view := _visible(world)
	var hit: Vector2 = lab.view.unproject_position(world) if in_view else _edge_point(world)
	if in_view:
		var p := Vector2(size.x * 0.5, size.y - 104)
		if not lab.sling.swinging():
			draw_line(p, hit, Color("18250799"), 5.0, true)
			draw_line(p, hit, BEAM, 2.3, true)
		for radius in [19.0, 22.0]:
			draw_circle(hit, radius, INK, false, 2.5, true)
		draw_circle(hit, 20.5, BEAM, false, 2.5, true)
	else:
		if lab.view.is_position_behind(world):
			var tag := Vector2(clampf(hit.x, 72, size.x - 72), hit.y)
			_panel(tag - Vector2(54, 17), 108, 34, INK)
			_label("BEHIND", tag + Vector2(0, 5), 14, BEAM, true)
			return
		var dir := (hit - size * 0.5).normalized()
		var side := dir.orthogonal() * 9.0
		draw_circle(hit, 19, INK, true, -1, true)
		draw_colored_polygon(
			PackedVector2Array([hit + dir * 13, hit - dir * 8 + side, hit - dir * 8 - side]), BEAM
		)


func _line_meter(index: int, still: bool) -> void:
	var line = lab.sling.lines[index]
	var color: Color = LINES[index]
	var p := Vector2(26 if index == 0 else size.x - 300, size.y - 102)
	_panel(p, 274, 76, INK)
	var button: String = [["LT", "RT"], ["LMB", "RMB"], ["LT", "RT"]][lab.controls.device][index]
	var lit: bool = line.down or line.attached
	var status := "FREE" if still else "GLIDING"
	if line.attached:
		status = "LATCHED"
		if lab.sling.braced():
			status = "LOADING" if line.down and not line.firing else "BRACED"
			if line.tension >= 1.0:
				status = "FULL"
	if lab.sling.swinging() and line.attached:
		status = "TAUT" if line.tension > 0.001 else "SLACK"
		if line.reeling:
			status = "REELING" if line.tension < lab.swing.reel_stall_load else "AT LIMIT"
	if lab.pull != null and line.attached:
		status = "PULLING" if line.tension > 0.001 else "SLACK"
	if lab.controls.device == lab.controls.Device.TOUCH and lab.pull == null:
		if lab.can_retract(index):
			var pad: Rect2 = lab.controls.retract_pad(index, size)
			var action := "CUT LEFT" if index == 0 else ("CLEAR BOTH" if still else "CUT RIGHT")
			_panel(pad.position, pad.size.x, pad.size.y, INK)
			_label(action, pad.get_center() + Vector2(0, 6), 16, color, true)
	var keybox := Rect2(p + Vector2(15, 13), Vector2(61, 34))
	draw_rect(keybox, color, lit, -1.0 if lit else 2.0)
	_label(button, keybox.get_center() + Vector2(0, 6), 16, INK if lit else color, true)
	if line.attached:
		_label(status, p + Vector2(89, 27), 14, CHALK)
		_label("%.1f m" % lab.sling.cable_length(index), p + Vector2(89, 46), 14, SOFT)
	else:
		_label(status, p + Vector2(89, 36), 16, CHALK)
	var meter: float = line.tension
	var value := "%d%%" % roundi(meter * 100)
	if lab.sling.swinging() and line.attached:
		value = "%.1f kN" % (meter * lab.sling.full_tension_n / 1000.0)
		meter /= lab.swing.reel_stall_load
	_label(value, p + Vector2(227, 36), 14, color, true)
	for tick in 20:
		var bar := Rect2(p + Vector2(16 + tick * 12.2, 55), Vector2(10, 7))
		draw_rect(bar, Color("465362"))
		bar.size.x *= clampf(meter * 20.0 - tick, 0, 1)
		if bar.size.x > 0:
			draw_rect(bar, color)


func _prompt(still: bool, valid: bool, speed: float) -> void:
	var sling = lab.sling
	var mode: int = lab.controls.device
	var pair: String = ["LT + RT", "LMB + RMB", "LT + RT"][mode]
	var aim: String = ["Right stick to aim", "Mouse to aim", "Drag to aim"][mode]
	var left: String = ["LT", "LMB", "LT"][mode]
	var right: String = ["RT", "RMB", "RT"][mode]
	var title := "SET TWO ANCHORS"
	var tip := aim + "    /    " + left + " and " + right + " to latch"
	var ready := false
	var clear := "Clear both" if mode == 2 else "B to clear"
	if lab.pull != null:
		title = "LAUNCHING"
		tip = "Cables releasing"
	elif sling.swinging():
		var which := left if sling.lines[0].attached else right
		if sling.lines[0].attached and sling.lines[1].attached:
			which = "Either trigger" if mode == 0 else "Either line"
		title = (
			"CARVING" if sling.lines[0].tension + sling.lines[1].tension > 0.001 else "LINE SLACK"
		)
		if sling.lines[0].reeling or sling.lines[1].reeling:
			title = "REELING"
		var cuts := "X left   B right" if mode != 2 else "Tap Cut to detach"
		tip = "Hold " + which + " to reel    /    " + cuts
	elif not still:
		title = "COASTING"
		if lab.release_speed > 0:
			title = "CATCH %.1f    /    EXIT %.1f m/s" % [lab.catch_speed, lab.release_speed]
		tip = "Aim and tap " + left + " or " + right + " to catch a surface"
	elif lab.controls.desktop and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		title = "MOUSE FREE"
		tip = "Click to capture"
	elif sling.braced():
		title = "LOAD BOTH LINES"
		tip = "Hold " + pair + "    /    " + clear
		if sling.ready_pair() and sling.paired_hold:
			title = "READY TO LAUNCH"
			tip = "Release both to launch    /    " + clear
			ready = true
			var end: Vector2 = lab.forecast()
			if lab.glide.at_bumper(end):
				title = "BUMPER AHEAD"
			elif lab.glide.bounds.grow(-0.01).has_point(end):
				title = "COAST TO STOP"
			if speed < sling.minimum_speed:
				title = "TOO LITTLE PULL"
				tip = "Adjust tension    /    " + clear
				ready = false
	elif not valid:
		title = "OUT OF REACH"
		tip = "Aim for a green circle within %.0f m" % sling.max_anchor_distance
	elif sling.lines[0].attached or sling.lines[1].attached:
		title = "SET SECOND ANCHOR"
		tip = "Tap " + (right if sling.lines[0].attached else left) + "    /    " + clear
	var center := Vector2(size.x * 0.5, size.y - 64)
	var width := minf(480.0, size.x - 632.0)
	_panel(center - Vector2(width * 0.5, 38), width, 76, INK)
	_label(title, center - Vector2(0, 3), 19, BEAM if ready else CHALK, true)
	_label(tip, center + Vector2(0, 22), 15, SOFT, true)


func _swing_key() -> void:
	var pos := Vector2(26, 98)
	var both: bool = lab.sling.lines[0].attached and lab.sling.lines[1].attached
	_panel(pos, 204, 93, INK)
	_label("CATCH    %.1f m/s" % lab.catch_speed, pos + Vector2(17, 24), 15, CHALK)
	if lab.swing.show_arc:
		draw_line(pos + Vector2(17, 46), pos + Vector2(58, 46), ARC, 3, true)
		_label("Stay attached", pos + Vector2(69, 51), 14, CHALK)
	draw_dashed_line(pos + Vector2(17, 71), pos + Vector2(58, 71), BEAM, 2.5, 6)
	_label("Cut both" if both else "Cut now", pos + Vector2(69, 76), 14, CHALK)


## Project the actual floor path below the player, clipping each segment at the eye.
func _ground_path(points: PackedVector2Array, color: Color, dashed: bool) -> void:
	var camera: Camera3D = lab.view
	for i in range(1, points.size()):
		var a := FloorPlane.world_at(points[i - 1], 0.08)
		var b := FloorPlane.world_at(points[i], 0.08)
		var da := -camera.to_local(a).z
		var db := -camera.to_local(b).z
		if maxf(da, db) < 0.35:
			continue
		if da < 0.35:
			a = a.lerp(b, (0.35 - da) / (db - da))
		elif db < 0.35:
			b = b.lerp(a, (0.35 - db) / (da - db))
		var u := camera.unproject_position(a)
		var v := camera.unproject_position(b)
		if u.distance_squared_to(v) < 0.001:
			continue
		if dashed:
			draw_dashed_line(u, v, INK, 5, 12)
			draw_dashed_line(u, v, color, 2.6, 12)
		else:
			draw_line(u, v, Color(INK, 0.72), 6.0, true)
			draw_line(u, v, color, 3.3, true)
			if i == points.size() - 1:
				draw_circle(v, 5.0, color, true, -1, true)
