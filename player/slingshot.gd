extends Node
## Both triggers run the same rules. A flying line can never arm a standstill launch.
signal launched(path)
signal latched(index: int)
signal dropped(index: int)
signal loaded(index: int)

const BumperField = preload("res://room/bumper_field.gd")
const ElasticLaunch = preload("res://player/elastic_launch.gd")
@export_group("Controls")
@export_range(0.08, 0.5, 0.01) var hold_seconds: float = 0.21
@export_range(0.04, 0.35, 0.01) var pair_window: float = 0.17
@export_group("Tension")
@export_range(0.2, 3.0, 0.05) var full_load_seconds: float = 1.0
@export_range(20.0, 200.0, 1.0) var player_mass_kg: float = 80.0
@export_range(500, 10000, 50) var full_tension_n: float = 4800.0
## Stretch relative to unstretched length when the meter reads 100%.
@export_range(0.02, 0.8, 0.01) var strain_at_full_load: float = 0.25
@export_range(0.01, 0.3, 0.01) var minimum_load: float = 0.06
@export_range(0.1, 4.0, 0.1) var minimum_speed: float = 1.0


class Line:
	var attached := false
	var anchor := Vector3.ZERO
	var tension := 0.0
	var rest_length := 0.0
	var reeling := false
	var down := false
	var firing := false
	var elapsed := 0.0


var lines: Array[Line] = [Line.new(), Line.new()]
var in_flight := false
var pending := -1
var time_left := 0.0
var origin := Vector3.ZERO
var bounds: Rect2
var field: BumperField
var body_radius: float
var _solution: ElasticLaunch
var _key: Array = []


func reset() -> void:
	in_flight = false
	lines = [Line.new(), Line.new()]
	pending = -1
	time_left = 0.0


func cancel_inputs() -> void:
	pending = -1
	for line in lines:
		line.reeling = false
		line.down = false
		line.firing = false
		line.elapsed = 0.0


func set_flight(moving: bool) -> void:
	if moving == in_flight:
		return
	in_flight = moving
	cancel_inputs()
	# A glide that runs out of speed leaves any anchors set but uncharged.
	for line in lines:
		line.tension = 0.0


func swinging() -> bool:
	return in_flight and (lines[0].attached or lines[1].attached)


func braced() -> bool:
	return not in_flight and lines[0].attached and lines[1].attached


func ready_pair() -> bool:
	return braced() and lines[0].tension >= minimum_load and lines[1].tension >= minimum_load


func cable_length(index: int) -> float:
	var line := lines[index]
	return origin.distance_to(line.anchor) if line.attached else 0.0


func solution() -> ElasticLaunch:
	# Only a different brace or different physics tuning warrants another solve.
	var key := [
		origin,
		bounds,
		field,
		body_radius,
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
			body_radius
		)
	return _solution


func prediction() -> Vector2:
	return solution().velocities[-1]


func press(index: int, hit: Vector3) -> void:
	if lines[index].down:
		return
	if pending == index:
		_detach(index)
	var line := lines[index]
	line.down = true
	line.elapsed = 0.0
	line.firing = not line.attached
	if line.firing and hit.is_finite():
		line.attached = true
		line.anchor = hit
		line.rest_length = origin.distance_to(hit)
		latched.emit(index)


func release(index: int) -> void:
	var line := lines[index]
	if not line.down:
		return
	line.down = false
	line.reeling = false
	if line.firing or line.elapsed >= hold_seconds:
		return
	if not ready_pair():
		_detach(index)
	elif pending == 1 - index:
		pending = -1
		var launch := solution()
		# Keep a cancelled pair attached so the player can adjust or replace an anchor.
		if launch.velocities[-1].length() >= minimum_speed:
			cancel_inputs()
			launched.emit(launch)
	else:
		# Only a loaded brace delays a lone detach for the second tap.
		pending = index
		time_left = pair_window


func _detach(index: int) -> void:
	pending = -1
	lines[index] = Line.new()
	if not in_flight:
		lines[1 - index].tension = 0.0
	dropped.emit(index)


func step(delta: float) -> void:
	if pending >= 0:
		time_left -= delta
		if time_left <= 0.0:
			_detach(pending)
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
		var was_full := line.tension >= 1.0
		var dt := minf(delta, line.elapsed - hold_seconds)
		line.tension = minf(1.0, line.tension + dt / full_load_seconds)
		if not was_full and line.tension >= 1.0:
			loaded.emit(index)
