extends Node
## Both triggers run the same rules. A flying line can never arm a standstill launch.
signal launched(path)
signal latched(index: int)
signal dropped(index: int)
signal loaded(index: int)

const CableRoute = preload("res://player/cable_route.gd")
const BumperField = preload("res://room/bumper_field.gd")
const ElasticLaunch = preload("res://player/elastic_launch.gd")
@export_group("Controls")
@export_range(0.08, 0.5, 0.01) var hold_seconds: float = 0.21
## Maximum deployed length, including any cable bent around a bumper.
@export_range(4.0, 200.0, 1.0) var max_anchor_distance := 56.0
@export_group("Tension")
@export_range(0.2, 3.0, 0.05) var full_load_seconds: float = 1.65
## Zero is linear. A higher setting moves more of the gain to the start of the hold.
@export_range(0.0, 0.95, 0.05) var load_resistance := 0.65
@export_range(20.0, 200.0, 1.0) var player_mass_kg: float = 80.0
@export_range(500, 10000, 50) var full_tension_n: float = 4800.0
## Stretch relative to unstretched length when the meter reads 100%.
@export_range(0.02, 0.8, 0.01) var strain_at_full_load: float = 0.25
@export_range(0.01, 0.3, 0.01) var minimum_load: float = 0.06
@export_range(0.1, 4.0, 0.1) var minimum_speed: float = 1.0


class Line:
	var attached := false
	var anchor := Vector3.ZERO
	var route := CableRoute.new()
	var charge := 0.0
	var tension := 0.0
	var rest_length := 0.0
	var reeling := false
	var down := false
	var firing := false
	var elapsed := 0.0


var lines: Array[Line] = [Line.new(), Line.new()]
var in_flight := false
var paired_hold := false
var origin := Vector3.ZERO
var bounds: Rect2
var field: BumperField
var body_radius: float
var _solution: ElasticLaunch
var _key: Array = []


func reset() -> void:
	_key.clear()
	in_flight = false
	lines = [Line.new(), Line.new()]
	paired_hold = false


func cancel_inputs() -> void:
	paired_hold = false
	for line in lines:
		line.reeling = false
		line.down = false
		line.firing = false
		line.elapsed = 0.0


func set_flight(moving: bool) -> void:
	if moving == in_flight:
		return
	in_flight = moving
	_key.clear()
	cancel_inputs()
	# A glide that runs out of speed leaves any anchors set but uncharged.
	for line in lines:
		line.tension = 0.0
		line.charge = 0.0


func swinging() -> bool:
	return in_flight and (lines[0].attached or lines[1].attached)


func braced() -> bool:
	return not in_flight and lines[0].attached and lines[1].attached


func ready_pair() -> bool:
	return braced() and lines[0].tension >= minimum_load and lines[1].tension >= minimum_load


func cable_length(index: int) -> float:
	var line := lines[index]
	return line.route.length if line.attached else 0.0


func can_reach(hit: Vector3) -> bool:
	return hit.is_finite() and origin.distance_to(hit) <= max_anchor_distance


func solution() -> ElasticLaunch:
	# Only a different brace or different physics tuning warrants another solve.
	var key := [
		origin,
		bounds,
		field,
		body_radius,
		max_anchor_distance,
		player_mass_kg,
		full_tension_n,
		strain_at_full_load,
		lines[0].anchor,
		lines[0].tension,
		lines[1].anchor,
		lines[1].tension
	]
	if key != _key:
		_key = key
		_solution = ElasticLaunch.new(
			origin,
			lines,
			bounds,
			player_mass_kg,
			full_tension_n,
			strain_at_full_load,
			field,
			body_radius,
			max_anchor_distance
		)
	return _solution


func prediction() -> Vector2:
	return solution().velocities[-1]


func press(index: int, hit: Vector3) -> void:
	var line := lines[index]
	if line.down:
		return
	line.down = true
	line.elapsed = 0.0
	line.firing = not line.attached
	if line.firing and can_reach(hit):
		line.attached = true
		line.anchor = hit
		line.route.update(hit, origin, field)
		line.rest_length = line.route.length
		latched.emit(index)
	if braced() and lines[1 - index].down:
		# A sustained two-trigger hold can flow straight from setting the pair.
		paired_hold = true
		for cable in lines:
			if cable.firing:
				cable.elapsed = 0.0
				cable.firing = false


func release(index: int) -> void:
	var line := lines[index]
	if not line.down:
		return
	line.down = false
	line.reeling = false
	if not paired_hold or lines[1 - index].down:
		return
	paired_hold = false
	if ready_pair():
		var launch := solution()
		if launch.velocities[-1].length() >= minimum_speed:
			cancel_inputs()
			launched.emit(launch)


func retract(index: int) -> void:
	if not in_flight and index == 1:
		# B clears the brace here, without moving the player or resetting the camera.
		cancel_inputs()
		detach(0)
		detach(1)
	else:
		detach(index)


func detach(index: int) -> void:
	if not lines[index].attached:
		return
	lines[index] = Line.new()
	if not in_flight:
		cancel_inputs()
		lines[1 - index].charge = 0.0
		lines[1 - index].tension = 0.0
	dropped.emit(index)


func step(delta: float) -> void:
	for index in 2:
		var line := lines[index]
		if not line.down:
			continue
		line.elapsed += delta
		if in_flight:
			line.reeling = line.attached and not line.firing and line.elapsed >= hold_seconds
			continue
		if line.firing or not braced() or line.elapsed <= hold_seconds:
			continue
		var was_full := line.charge >= 1.0
		var dt := minf(delta, line.elapsed - hold_seconds)
		line.charge = minf(1.0, line.charge + dt / full_load_seconds)
		# Evaluate from accumulated time so pauses and frame rate leave the curve intact.
		line.tension = line.charge * (1.0 + load_resistance * (1.0 - line.charge))
		if not was_full and line.charge >= 1.0:
			loaded.emit(index)
