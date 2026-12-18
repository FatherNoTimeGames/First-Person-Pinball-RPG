extends Resource
## Integrates both moving tethers in the same horizontal world as Glide.
## The preview uses the same step with copies, including reel rates, drag and collision sweeps.
const FloorPlane = preload("res://player/floor_plane.gd")
const Glide = preload("res://player/glide.gd")
const Slingshot = preload("res://player/slingshot.gd")
const SUBSTEP := 1.0 / 240.0

@export_group("Cable")
## Normal line extension at the slingshot's reference pull, as a fraction of length.
@export_range(0.01, 0.15, 0.005) var swing_strain := 0.035
@export_range(0.0, 1.5, 0.05) var damping_ratio := 0.82
@export_range(0.0, 16.0, 0.25) var reel_speed := 6.0
@export_range(0.5, 6.0, 0.1) var minimum_radius := 1.6
## Stop shortening under excessive load, especially with opposing lines.
@export_range(0.5, 3.0, 0.05) var reel_stall_load := 1.8
@export_group("Arc assist")
## Optional powered tangential push in m/s². Zero gives a passive line.
@export_range(0.0, 24.0, 0.5) var arc_push := 10.0
## Fade out the assist near this speed. Existing momentum is never clamped.
@export_range(8.0, 60.0, 1.0) var assist_limit := 34.0
@export_group("Prediction")
@export_range(0.2, 1.5, 0.05) var preview_seconds := 0.85
@export var show_arc := true

var _probe: Glide
var _copies := [Slingshot.Line.new(), Slingshot.Line.new()]
var _contact := Vector2.INF


func _ensure_probe(motion: Glide) -> void:
	# Give the scratch motion the lifetime of this room, outside the saved scene.
	if not is_instance_valid(_probe):
		_probe = Glide.new()
		_probe.name = "Forecast"
		motion.add_child(_probe)
		_probe.bounced.connect(_record_contact)


func _record_contact() -> void:
	if not _contact.is_finite():
		_contact = _probe.point


func advance(motion: Glide, rig: Slingshot, delta: float) -> void:
	_move(motion, rig.lines, rig, delta)


func _move(motion: Glide, lines: Array, rig: Slingshot, delta: float) -> void:
	var remaining := delta
	_route_lines(motion, lines, rig)
	while remaining > 0.0000001 and not motion.at_rest():
		var dt := minf(remaining, SUBSTEP)
		remaining -= dt
		var velocity := motion.velocity
		var speed := velocity.length()
		var force := Vector2.ZERO
		var assist := Vector2.ZERO
		for line: Slingshot.Line in lines:
			if not line.attached:
				continue
			var route := line.route
			var length := route.length
			var winding := line.reeling
			if winding:
				# Do not lengthen a line latched closer than the minimum reel radius.
				var vertical := line.anchor.y - rig.origin.y
				var shortest := Vector2(route.fixed_span + minimum_radius, vertical).length()
				var power := clampf((reel_stall_load - line.tension) / 0.35, 0.0, 1.0)
				line.rest_length = minf(
					line.rest_length, maxf(shortest, line.rest_length - reel_speed * power * dt)
				)
			var extension := length - line.rest_length
			line.tension = 0.0
			if extension < 0.0 or length < 0.0001:
				continue
			var inward := route.inward
			var radial_speed := -velocity.dot(inward)
			# Soft catch, with a stiffness ceiling for very short lines.
			var k := rig.full_tension_n / (swing_strain * maxf(line.rest_length, 1.0))
			k = minf(k, rig.player_mass_kg * 10000.0)
			var damping := 2.0 * damping_ratio * sqrt(k * rig.player_mass_kg)
			var tension := maxf(0.0, k * extension + damping * radial_speed)
			line.tension = tension / rig.full_tension_n
			force += inward * tension
			if tension > 0.0 and arc_push > 0.0 and speed < assist_limit:
				# Keep the sign of existing tangential motion. Neither the view nor
				# a purely radial catch can choose a direction or create a turn.
				var tangent := inward.normalized().orthogonal()
				var alignment := velocity.dot(tangent) / maxf(speed, 1.0)
				var weight := minf(1.0, tension / (rig.player_mass_kg * 8.0))
				assist += tangent * alignment * weight * inward.length()
		var fade := clampf((assist_limit - speed) / 4.0, 0.0, 1.0)
		var acceleration := force / rig.player_mass_kg + assist.limit_length(1.0) * arc_push * fade
		motion.velocity += acceleration * dt
		motion.step(dt)
		_route_lines(motion, lines, rig)


## Check both on entry and after each substep. Forecasts own private routes and
## never emit a detach event or change either of the player's live lines.
func _route_lines(motion: Glide, lines: Array, rig: Slingshot) -> void:
	var eye := FloorPlane.world_at(motion.point, rig.origin.y)
	for i in 2:
		var line: Slingshot.Line = lines[i]
		if not line.attached:
			continue
		line.route.update(line.anchor, eye, motion.field)
		if line.route.length > rig.max_anchor_distance:
			if motion == _probe:
				line.attached = false
			else:
				rig.detach(i)


## Assumes the current reel inputs stay constant. Stop at the first wall or bumper.
func forecast(motion: Glide, rig: Slingshot) -> PackedVector2Array:
	_ensure_probe(motion)
	var points := PackedVector2Array([motion.point])
	_probe.point = motion.point
	_probe.velocity = motion.velocity
	_probe.bounds = motion.bounds
	_probe.field = motion.field
	_probe.body_radius = motion.body_radius
	_probe.drag = motion.drag
	_probe.drag_taper = motion.drag_taper
	_probe.peak_speed = motion.peak_speed
	_probe.stop_speed = motion.stop_speed
	_probe.rebound_retention = motion.rebound_retention
	_contact = Vector2.INF
	for i in 2:
		var source := rig.lines[i]
		var copy: Slingshot.Line = _copies[i]
		copy.attached = source.attached
		copy.anchor = source.anchor
		copy.route.copy_from(source.route)
		copy.rest_length = source.rest_length
		copy.reeling = source.reeling
		copy.tension = source.tension
	var samples := ceili(preview_seconds * 30.0)
	for i in samples:
		_move(_probe, _copies, rig, minf(1.0 / 30.0, preview_seconds - i / 30.0))
		if _contact.is_finite():
			points.append(_contact)
			break
		points.append(_probe.point)
		if _probe.at_rest():
			break
	return points
