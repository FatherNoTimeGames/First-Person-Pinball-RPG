extends RefCounted
## The aim marker and trigger resolve the same visible surface in world space.
const PlaneXZ = preload("res://player/floor_plane.gd")
var point := Vector3.INF
var enemy := -1
var _local := Vector3.ZERO


func clear() -> void:
	point = Vector3.INF
	enemy = -1


func _save(hit: Vector3, pair) -> Vector3:
	point = hit
	enemy = pair.surface_id(hit) if pair != null else -1
	if enemy >= 0:
		_local = hit - PlaneXZ.world_at(pair.bodies[enemy].point, 0)
	return point


func _visible(room, pair, eye: Vector3, hit: Vector3) -> bool:
	var toward := eye.direction_to(hit)
	var distance := minf(
		pair.pick(eye, toward) if pair != null else INF, room.field.aim_distance(eye, toward)
	)
	return absf(distance - eye.distance_to(hit)) < 0.003


func resolve(
	room, pair, eye: Vector3, ray: Vector3, reach: float, margin: float, multiplier: float
) -> Vector3:
	var direct: Vector3 = room.hit(eye, ray)
	# While towing, RT can acquire only scenery. Keep the same bumper lock.
	if pair == null and enemy >= 0:
		clear()
	var target: float = pair.pick(eye, ray) if pair != null else INF
	var cylinder: float = room.field.aim_distance(eye, ray)
	var distance := minf(target, cylinder)
	var straight := distance <= reach and distance <= eye.distance_to(direct) + 0.001
	var enemy_margin := margin * multiplier
	# Preserve a local contact as either end moves. Direct hits on another object take priority.
	if point.is_finite():
		var old := point if enemy < 0 else PlaneXZ.world_at(pair.bodies[enemy].point, 0) + _local
		var cone := enemy_margin if enemy >= 0 else margin
		var same := not straight or _same_surface(room, pair, eye + ray * distance, old)
		if (
			same
			and old.distance_to(eye) <= reach
			and ray.angle_to(eye.direction_to(old)) <= deg_to_rad(cone)
			and _visible(room, pair, eye, old)
		):
			point = old
			return old
	clear()
	if straight:
		return _save(eye + ray * distance, pair)
	var best := Vector3.INF
	var angle := INF
	for choice in [
		pair.shapes.assisted_point(eye, ray, reach, enemy_margin) if pair != null else Vector3.INF,
		room.field.assisted_point(eye, ray, reach, margin)
	]:
		if choice.is_finite() and _visible(room, pair, eye, choice):
			var correction := ray.angle_to(eye.direction_to(choice))
			if correction < angle:
				best = choice
				angle = correction
	if best.is_finite():
		return _save(best, pair)
	return direct if eye.distance_to(direct) <= reach else Vector3.INF


func _same_surface(room, pair, hit: Vector3, old: Vector3) -> bool:
	var id: int = pair.surface_id(hit) if pair != null else -1
	if enemy >= 0 or id >= 0:
		return id == enemy
	var field = room.field
	for i in field.centers.size():
		var r: float = field.radii[i] + 0.001
		if PlaneXZ.project(hit).distance_to(field.centers[i]) <= r:
			return PlaneXZ.project(old).distance_to(field.centers[i]) <= r
	return false
