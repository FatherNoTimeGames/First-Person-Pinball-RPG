extends Node
## Both triggers run the same rules. Bracing and impulse never depend on spawn.
signal launched(velocity: Vector2)
signal latched(index: int)
signal dropped(index: int)
signal loaded(index: int)

const FloorPlane = preload("res://player/floor_plane.gd")
@export_group("Controls")
@export_range(0.08, 0.5, 0.01) var hold_seconds: float = 0.21
@export_range(0.04, 0.35, 0.01) var pair_window: float = 0.17
@export_group("Tension")
@export_range(0.2, 3.0, 0.05) var full_load_seconds: float = 1.0
@export_range(2.0, 35.0, 0.5) var speed_per_line: float = 14.0
@export_range(0.01, 0.3, 0.01) var minimum_load: float = 0.06
@export_range(0.1, 4.0, 0.1) var minimum_speed: float = 1.0


class Line:
	var attached := false
	var anchor := Vector3.ZERO
	var tension := 0.0
	var down := false
	var firing := false
	var elapsed := 0.0


var lines: Array[Line] = [Line.new(), Line.new()]
var pending := -1
var time_left := 0.0
var origin := Vector2.ZERO


func reset() -> void:
	lines = [Line.new(), Line.new()]
	pending = -1
	time_left = 0.0


func cancel_inputs() -> void:
	pending = -1
	for line in lines:
		line.down = false
		line.firing = false
		line.elapsed = 0.0


func braced() -> bool:
	return lines[0].attached and lines[1].attached


func ready_pair() -> bool:
	return braced() and lines[0].tension >= minimum_load and lines[1].tension >= minimum_load


func prediction() -> Vector2:
	var v := Vector2.ZERO
	for line in lines:
		if line.attached:
			var target := FloorPlane.project(line.anchor)
			v += (target - origin).normalized() * line.tension * speed_per_line
	return v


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
		latched.emit(index)


func release(index: int) -> void:
	var line := lines[index]
	if not line.down:
		return
	line.down = false
	if line.firing or line.elapsed >= hold_seconds:
		return
	if not ready_pair():
		_detach(index)
	elif pending == 1 - index:
		pending = -1
		var launch := prediction()
		# Keep a cancelled pair attached so the player can adjust or replace an anchor.
		if launch.length() >= minimum_speed:
			reset()
			launched.emit(launch)
	else:
		# Only a loaded brace delays a lone detach for the second tap.
		pending = index
		time_left = pair_window


func _detach(index: int) -> void:
	pending = -1
	lines[index] = Line.new()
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
		if line.firing or not braced() or line.elapsed <= hold_seconds:
			continue
		var was_full := line.tension >= 1.0
		var dt := minf(delta, line.elapsed - hold_seconds)
		line.tension = minf(1.0, line.tension + dt / full_load_seconds)
		if not was_full and line.tension >= 1.0:
			loaded.emit(index)
