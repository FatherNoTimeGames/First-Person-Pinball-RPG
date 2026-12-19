extends Node
## Travel-relative quick pulls use the same cable as the aimed grapple.
signal pulled
const PlaneXZ = preload("res://player/floor_plane.gd")
const Glide = preload("res://player/glide.gd")
const Grapple = preload("res://single_grapple/grapple.gd")
@export_range(0.1, 8, 0.1) var minimum_speed := 1.0
@export_group("Quick pulls")
@export_range(0.05, 0.4, 0.01) var hold_seconds := 0.14
@export_range(1, 45, 1) var tap_degrees := 16.0
@export_range(2, 25, 1) var tap_reach := 8.0
@export_range(4, 54, 1) var hold_reach := 23.0
## Wider than manual aim. The short and long rays still have their own reach.
@export_range(0.0, 35.0, 0.5) var side_assist_degrees := 12.0

var motion: Glide
var rig: Grapple
var room
var side := 0
var _held := 0.0


func reset() -> void:
	side = 0
	_held = 0.0


func _right() -> Vector2:
	var v := motion.velocity.normalized()
	return Vector2(-v.y, v.x)


func _catch(reach: float) -> bool:
	# Prefer the nearest blocking face. The floor itself is a reachable surface.
	var origin := PlaneXZ.world_at(motion.point, rig.height)
	var direction := PlaneXZ.world_at(_right() * side * reach, -rig.height).normalized()
	var limit := minf(rig.max_anchor_distance, Vector2(reach, rig.height).length())
	if rig.enemy_line != null:
		return rig.catch_at(room.hit(origin, direction, side_assist_degrees, limit), true)
	return rig.catch_at(rig.pick(room, origin, direction, side_assist_degrees, limit), true)


func pull(request: int, down: bool) -> void:
	if down:
		if (
			rig.enemy_line != null
			and rig.swinging()
			and not rig.side_active()
			and motion.velocity.length() >= minimum_speed
		):
			rig.cut()
		if side == 0 and rig.line == null and motion.velocity.length() >= minimum_speed:
			reset()
			side = request
		return
	if request != side:
		return
	if rig.side_active():
		rig.cut()
	elif _held < hold_seconds and motion.velocity.length() >= minimum_speed and _catch(tap_reach):
		var heading := motion.velocity.angle_to(rig.line.route.inward)
		var limit := deg_to_rad(tap_degrees)
		motion.velocity = motion.velocity.rotated(clampf(heading, -limit, limit))
		pulled.emit()
		rig.cut()
	reset()


func advance(dt: float) -> void:
	if motion.velocity.length() < minimum_speed:
		if not rig.side_active():
			reset()
		return
	if side != 0:
		_held += dt
		if _held >= hold_seconds and not rig.side_active():
			if _catch(hold_reach):
				pulled.emit()
			else:
				reset()
