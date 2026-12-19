extends "res://ui/instruments.gd"
## Reuse the original range reticle, trajectory laser, floor guides and drawing helpers.
const CABLE := Color("ffb45d")
const ENEMY := Color("ff55c8")
const LOCK := Color("58daff")
const THROW := Color("ffdc58")

## Reuse the near-future path for a few frames while the swing is unchanged.
## The reticle, exit guide and launch preview always follow live input.
@export_range(10, 120, 1) var swing_preview_hz := 20.0
var can_launch := false
var in_range := false
var _sampled_tow
var _sampled_enemy_reel := false
var _sampled_line
var _sampled_at := -1.0
var _sampled_reel := false
var _sampled_hop := false
var _arc := PackedVector2Array()


func _swing_path() -> PackedVector2Array:
	var rig = lab.sling
	var motion = lab.glide
	var age: float = motion._clock - _sampled_at
	var reeling: bool = rig.line != null and rig.line.reeling
	var towing: bool = rig.enemy_line != null and rig.enemy_line.reeling
	if (
		rig.line != _sampled_line
		or age < 0
		or age >= 1.0 / swing_preview_hz
		or _sampled_reel != reeling
		or _sampled_tow != rig.enemy_line
		or _sampled_enemy_reel != towing
		or _sampled_hop != motion.hopping()
		or _arc.size() <= 2
	):
		_arc = rig.preview().points
		_sampled_line = rig.line
		_sampled_at = motion._clock
		_sampled_reel = reeling
		_sampled_tow = rig.enemy_line
		_sampled_enemy_reel = towing
		_sampled_hop = motion.hopping()
		return _arc
	var passed := mini(floori(age / rig.SAMPLE_SECONDS), _arc.size() - 2)
	var path := _arc.slice(passed)
	path[0] = motion.point
	return path


func _draw() -> void:
	if not lab or not lab.is_node_ready():
		return
	var motion = lab.glide
	var rig = lab.sling
	var throw_path := PackedVector2Array()
	var color := THROW if lab.pace.aligned else LOCK
	if lab.pace.flash > 0:
		for i in 10:
			var edge := Rect2(Vector2.ZERO, size).grow(-3.0 * i)
			draw_rect(edge, Color(color, 0.32 * lab.pace.flash * (1.0 - i / 10.0)), false, 3.0)
	if rig.enemy_line != null:
		var enemy = lab.targets.live.bodies[rig.enemy_line.target]
		var run: Vector2 = enemy.forecast(enemy.velocity) - enemy.point
		if run.length() > 0.1:
			var endpoint: Vector2 = (
				enemy.point + run.limit_length(minf(18.0, enemy.velocity.length() * 0.75))
			)
			throw_path = PackedVector2Array([enemy.point, endpoint])
			_ground_path(throw_path, color, true)

	var target: Vector3 = lab.aim_point()
	var powered: bool = rig.charging() or rig.launching()
	var speed: float = motion.velocity.length()
	var end: Vector2 = motion.point if powered else rig.release_target()
	var path := PackedVector2Array()
	if rig.line != null or rig.enemy_line != null:
		if powered:
			var preview: Dictionary = rig.preview()
			path = preview.points
			end = path[-1]
			speed = preview.speed
			_ground_path(path, BEAM, false)
		else:
			path = _swing_path()
			_ground_path(path, ARC, false)
			_ground_path(PackedVector2Array([motion.point, end]), BEAM, true)
		for line in [rig.line, rig.enemy_line]:
			if line != null:
				var offset := 0.0
				if rig.line != null and rig.enemy_line != null:
					offset = -48.0 if line == rig.enemy_line else 48.0
				_wire(line.route.lead, ENEMY if line.target >= 0 else CABLE, offset)
	if speed > motion.stop_speed:
		var world := FloorPlane.world_at(end, lab.eye_height)
		if powered and _visible(world):
			# The ground line is the actual route. Only mark its endpoint here.
			var hit: Vector2 = lab.view.unproject_position(world)
			draw_circle(hit, 20, INK, false, 5.0, true)
			draw_circle(hit, 20, BEAM, false, 2.5, true)
		else:
			_laser(end)
	var spot: Vector3 = lab.lock.point
	if spot.is_finite() and _visible(spot):
		_lock_reticle(lab.view.unproject_position(spot), LOCK)
	var hook = rig.enemy_line if rig.enemy_line != null else rig.line
	if hook != null and hook.target >= 0 and hook.route.bends.is_empty() and _visible(hook.anchor):
		_lock_reticle(
			lab.view.unproject_position(hook.anchor), THROW if lab.pace.aligned else ENEMY
		)
	in_range = target.is_finite()
	can_launch = (
		rig.charging() and speed >= rig.minimum_speed and rig.line.tension >= rig.minimum_load
	)
	_reticle(in_range)
	_map(end, speed > motion.stop_speed, target, path, throw_path)
	_info(speed, target.is_finite())


func _lock_reticle(at: Vector2, tint: Color) -> void:
	for ink in [INK, tint]:
		var width := 5.0 if ink == INK else 2.5
		draw_circle(at, 19, ink, false, width, true)
		for d in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
			draw_line(at + d * 19, at + d * 26, ink, width, true)


func _wire(lead: Vector3, tint: Color, offset: float) -> void:
	var hit: Vector2 = lab.view.unproject_position(lead) if _visible(lead) else _edge_point(lead)
	var start := Vector2(size.x * 0.5 + offset, size.y + 4)
	draw_line(start, hit, INK, 5.0, true)
	draw_line(start, hit, tint, 2.5, true)
	draw_circle(hit, 7, INK, false, 4, true)
	draw_circle(hit, 7, tint, false, 2, true)


func _info(speed: float, valid: bool) -> void:
	var rig = lab.sling
	var input = lab.controls
	var touch: bool = input.device == input.Device.TOUCH
	var reset: String = ["Y   RESTART", "R   RESTART", "TAP TO RESTART"][input.device]
	var fire: String = ["RT" if input.towing else "LT / RT", "RMB", "GRAPPLE"][input.device]
	var feet: String = ["RT" if input.left_owns() else "LT", "SHIFT", "LEAN"][input.device]
	var launch: String = ["A", "SPACE", "TAP"][input.device]
	if input.winding and input.device == input.Device.PAD:
		fire = "LT" if input.left_owns() else "RT"
	var sides: String = ["LB / RB", "Z / C", "PULL L / R"][input.device]
	var cut := "CUT" if touch else "B  CUT"
	var prompt := ""
	var readout := "GLIDE"
	var meter := 0.0
	if rig.charging():
		meter = rig.line.tension
		readout = "EXIT"
		prompt = ("%s  LAUNCH" % launch if can_launch else "HOLD %s TO CHARGE" % fire)
		var angle: float = rig.line.offset_degrees
		var bearing := (
			"CENTER"
			if absf(angle) < 0.05
			else "%.1f° %s" % [absf(angle), "L" if angle < 0.0 else "R"]
		)
		prompt += "    ·    %s  %s" % [feet if touch else feet + " AIM", bearing]
		if not touch and not input.steering():
			prompt += (
				"    ·    L STICK HOP"
				if input.device == input.Device.PAD
				else "    ·    ARROWS HOP"
			)
		prompt += "    ·    " + ("CUT" if touch else "B  CANCEL")
	elif rig.launching():
		readout = "PULL"
		prompt = "LAUNCH"
	elif lab.glide.at_rest() and not rig.side_active():
		readout = "REST"
		prompt = (
			"HOLD %s TO CHARGE" % fire
			if valid or rig.line != null
			else "AIM AT A TARGET OR THE FLOOR"
		)
		if rig.line != null:
			prompt += "    ·    %s" % cut
	elif rig.side_active():
		readout = "CARVE"
		prompt = "RELEASE TO GLIDE"
	elif rig.swinging():
		readout = "REEL" if rig.line.reeling else "CARVE"
		prompt = "RELEASE TO STOP REELING" if rig.line.reeling else "HOLD %s TO REEL" % fire
		if rig.enemy_line != null and rig.line.reeling:
			prompt = "RELEASE %s TO PAUSE" % fire
		prompt += "    ·    %s" % cut
	else:
		prompt = (
			"SWIPE TO HOP    ·    HOLD TO REEL"
			if touch
			else (
				"%s  GRAPPLE    ·    %s  PULL    ·    %s  HOP"
				% [fire, sides, "L STICK" if input.device == input.Device.PAD else "ARROWS"]
			)
		)
	_panel(Vector2(26, 24), 204, 68, INK)
	_label("HyperTension", Vector2(44, 52), 17, CHALK)
	_label(reset, Vector2(44, 78), 13, SOFT)
	_panel(Vector2(26, 98), 204, 60, INK)
	_label("MAX", Vector2(44, 121), 14, SOFT)
	_label("AVG", Vector2(44, 145), 14, SOFT)
	_label("%.1f m/s" % lab.pace.peak, Vector2(108, 121), 16, CHALK)
	_label("%.1f m/s" % lab.pace.average, Vector2(108, 145), 16, CHALK)
	if lab.pace.scale < 0.999:
		var tag := "ON TARGET" if lab.pace.aligned else "CATCH"
		_panel(Vector2(26, 164), 204, 32, INK)
		_label(
			"%s    %.2f×" % [tag, lab.pace.scale],
			Vector2(44, 186),
			14,
			THROW if lab.pace.aligned else LOCK
		)
	if rig.enemy_line != null:
		var y := 202 if lab.pace.scale < 0.999 else 164
		var reel: String = ["LT", "Q", ""][input.device]
		var hint := "TOW"
		if not touch:
			hint = "X  DROP" if rig.charging() else "%s  REEL    ·    X  DROP" % reel
		if rig.enemy_line.reeling:
			hint = "REELING" if touch else "REELING    ·    X  DROP"
		_panel(Vector2(26, y), 204, 32, INK)
		_label(hint, Vector2(44, y + 22), 14, ENEMY)
		var fraction: float = (
			rig.enemy_line.route.length / (rig.max_anchor_distance + rig.enemy_line.payout)
		)
		draw_rect(Rect2(26, y, 204 * fraction, 3), ENEMY)
	var origin := Vector2(size.x - 185, 188)
	_panel(origin, 159, 36, INK)
	_label(readout, origin + Vector2(12, 23), 13, SOFT)
	_label("%04.1f" % speed, origin + Vector2(65, 25), 20, BEAM)
	_label("m/s", origin + Vector2(125, 23), 13, CHALK)
	var center := Vector2(size.x * 0.5, size.y - 50)
	var width := maxf(350, font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 48)
	_panel(center - Vector2(width * 0.5, 23), width, 46, INK)
	_label(prompt, center + Vector2(0, 5), 15, CHALK, true)
	if rig.line != null:
		var left := center - Vector2(width * 0.5, 23)
		var amount: float = (
			meter if rig.charging() else rig.line.route.length / rig.deployed_limit()
		)
		draw_rect(Rect2(left, Vector2(width, 4)), SOFT.darkened(0.6))
		var ink := ENEMY if rig.line.target >= 0 else CABLE
		draw_rect(Rect2(left, Vector2(width * amount, 4)), ink)
		var status := (
			"%d%%  LOAD" % roundi(meter * 100.0)
			if rig.charging()
			else "%.1f / %.1f m" % [rig.line.route.length, rig.deployed_limit()]
		)
		_panel(origin + Vector2(0, 40), 159, 34, INK)
		_label(status, origin + Vector2(79, 63), 15, ink, true)
	if touch:
		for i in input.CAPTIONS.size():
			if not input.pad_visible(i):
				continue
			var rect: Rect2 = input.touch_rect(i, size)
			var caption: String = input.CAPTIONS[i]
			if i == input.Pad.HOP:
				caption = "SWIPE TO HOP"
			if i in [input.Pad.LEAN_LEFT, input.Pad.LEAN_RIGHT] and not rig.charging():
				caption = caption.replace("LEAN", "HOP")
			var ink := ENEMY if i in [input.Pad.REEL, input.Pad.DROP] else CHALK
			_panel(rect.position, rect.size.x, rect.size.y, INK)
			_label(
				caption,
				rect.get_center() + Vector2(0, 6),
				16,
				BEAM if input.fingers.values().has(i) else ink,
				true
			)


func _map(
	end: Vector2,
	show_path: bool,
	target: Vector3,
	arc: PackedVector2Array,
	throw_path: PackedVector2Array
) -> void:
	var pos := Vector2(size.x - 185, 24)
	var dimensions: Vector3 = lab.chamber.dimensions
	var extent := Vector2(dimensions.x, dimensions.z)
	var factor := minf(132.0 / extent.x, 196.0 / extent.y)
	var center := pos + Vector2(79.5, 80)
	var box := Rect2(center - extent * factor * 0.5, extent * factor)
	var base := Vector2(center.x, box.end.y)
	var player: Vector2 = base + _overhead(lab.glide.point) * factor
	_panel(pos, 159, 160, Color(INK, map_opacity))
	draw_rect(box, Color("738896"), false, 1.5)
	draw_dashed_line(base, Vector2(base.x, box.position.y), Color("647989"), 1, 4)
	var field = lab.chamber.field
	var colors := [Color("ff615b"), Color("4bdded"), Color("ffb958")]
	for i in field.centers.size():
		var disc := base + _overhead(field.centers[i]) * factor
		var radius := maxf(1.5, field.radii[i] * factor)
		draw_circle(disc, radius, colors[field.kinds[i]], true, -1, true)
	for i in 2:
		var weight := base + _overhead(lab.targets.live.bodies[i].point) * factor
		draw_rect(Rect2(weight - Vector2(2.5, 2.5), Vector2(5, 5)), lab.targets.COLORS[i])
	for line in [lab.sling.line, lab.sling.enemy_line]:
		if line == null:
			continue
		var tint := ENEMY if line.target >= 0 else CABLE
		var route := PackedVector2Array()
		for point in line.route.map_path(line.anchor, lab.glide.point, lab.chamber.field):
			route.append(base + _overhead(point) * factor)
		draw_polyline(route, tint, 1.7, true)
		draw_circle(base + _overhead(FloorPlane.project(line.anchor)) * factor, 3.5, tint, true)
	if lab.sling.line == null and target.is_finite():
		var aim := base + _overhead(FloorPlane.project(target)) * factor
		draw_dashed_line(player, aim, Color(CHALK, 0.64), 1.2, 3.5)
		draw_circle(aim, 3.5, CHALK, false, 1.3, true)
	if show_path:
		var carving: bool = (
			lab.sling.swinging() or (lab.sling.line == null and lab.sling.enemy_line != null)
		)
		var endpoint := base + _overhead(end) * factor
		if arc.size() > 1:
			var trail := PackedVector2Array()
			for point in arc:
				trail.append(base + _overhead(point) * factor)
			draw_polyline(trail, ARC if carving else BEAM, 2.5, true)
		if carving:
			draw_dashed_line(player, endpoint, BEAM, 2.0, 5.0)
		elif arc.is_empty():
			draw_line(player, endpoint, BEAM, 2.3, true)
		draw_circle(endpoint, 4.5, BEAM, false, 1.7, true)
	if not throw_path.is_empty():
		var origin := base + _overhead(throw_path[0]) * factor
		var tip := base + _overhead(throw_path[1]) * factor
		var tint := THROW if lab.pace.aligned else LOCK
		draw_line(origin, tip, INK, 4, true)
		draw_line(origin, tip, tint, 2, true)
		draw_circle(tip, 2.0, tint, true, -1, true)
	var facing := _overhead(FloorPlane.project(-lab.view.basis.z)).normalized()
	var wing := facing.orthogonal() * 4.5
	draw_colored_polygon(
		PackedVector2Array([player + facing * 12, player + wing, player - wing]), CHALK
	)
	draw_circle(player, 5.4, INK, true, -1, true)
	draw_circle(player, 3.8, CHALK, true, -1, true)
