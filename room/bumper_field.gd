@tool
extends RefCounted
## One set of dimensions for meshes, contact sweeps, sight lines, wraps and map icons.
enum Kind { BUMPER, PILLAR, POLE }
const FloorPlane = preload("res://player/floor_plane.gd")
var centers := PackedVector2Array()
var radii := PackedFloat32Array()
var heights := PackedFloat32Array()
var kinds := PackedInt32Array()
var size: Vector3


func _init(dimensions: Vector3) -> void:
	size = dimensions


func add_pairs(pairs: PackedVector2Array, kind: Kind, radius: float, height: float) -> void:
	# Preserve space for a full player sweep between neighbours and at the walls.
	var clearance := radius + 1.05
	var interior := Rect2(0, 0, size.z, size.x * 0.5).grow(-clearance)
	for p in pairs:
		if not interior.has_point(p):
			continue
		var clear := true
		for i in centers.size():
			if centers[i].distance_to(p) < radius + radii[i] + 2.1:
				clear = false
				break
		if clear:
			for side in [-1, 1]:
				centers.append(Vector2(p.x, side * p.y))
				radii.append(radius)
				heights.append(minf(height, size.y))
				kinds.append(kind)


## Return distance, planar normal and cylinder index. -1 means no cylinder.
func sweep(at: Vector2, direction: Vector2, padding := 0.0, limit := INF) -> Vector4:
	var best := Vector4(INF, 0, 0, -1)
	for i in centers.size():
		var r := radii[i] + padding
		var offset := centers[i] - at
		var forward := offset.dot(direction)
		if forward <= 0.000001 or forward > limit + r:
			continue
		var lateral := offset.cross(direction)
		if absf(lateral) >= r:
			continue
		var distance := maxf(0.0, forward - sqrt(r * r - lateral * lateral))
		if distance < best.x and distance <= limit:
			var normal := (direction * distance - offset).normalized()
			best = Vector4(distance, normal.x, normal.y, i)
	return best


## Intersect the horizontal disc and vertical slab, including an exposed top.
func ray_distance(i: int, eye: Vector3, ray: Vector3) -> float:
	var offset := centers[i] - FloorPlane.project(eye)
	var flat := FloorPlane.project(ray)
	var near := 0.0
	var far := INF
	var a := flat.length_squared()
	var c := offset.length_squared() - radii[i] * radii[i]
	if a > 0.0000001:
		var along := offset.dot(flat)
		var discriminant := a * radii[i] * radii[i] - flat.cross(offset) ** 2
		if discriminant < 0.0:
			return INF
		var half := sqrt(discriminant)
		near = maxf(near, (along - half) / a)
		far = (along + half) / a
	elif c > 0.0:
		return INF
	if ray.y < -0.000001:
		near = maxf(near, (heights[i] - eye.y) / ray.y)
		far = minf(far, -eye.y / ray.y)
	elif ray.y > 0.000001:
		far = minf(far, (heights[i] - eye.y) / ray.y)
	elif eye.y > heights[i]:
		return INF
	return near if near <= far else INF


func aim_distance(eye: Vector3, ray: Vector3) -> float:
	var distance := INF
	for i in centers.size():
		distance = minf(distance, ray_distance(i, eye, ray))
	return distance


## Find the smallest correction to an exposed rim. Only the shot changes.
## A little inset avoids a rope starting on the far side of a grazing tangent.
func assisted_point(eye: Vector3, ray: Vector3, reach: float, degrees: float) -> Vector3:
	var flat := FloorPlane.project(ray)
	var level := flat.length()
	if degrees <= 0.0 or level < 0.001:
		return Vector3.INF
	var forward := flat / level
	var origin := FloorPlane.project(eye)
	var best := deg_to_rad(degrees)
	var point := Vector3.INF
	for i in centers.size():
		var offset := centers[i] - origin
		var radius := radii[i]
		var distance := offset.length()
		if distance <= radius or distance - radius > reach or forward.dot(offset) <= 0.0:
			continue
		var bearing := forward.angle_to(offset)
		var edge := asin(radius / distance)
		var turn := signf(bearing) * maxf(0.0, absf(bearing) - edge * 0.985)
		var heading := forward.rotated(turn)
		var chord := sqrt(maxf(0.0, radius * radius - heading.cross(offset) ** 2))
		var travel := heading.dot(offset) - chord
		if travel > reach:
			continue
		var y := clampf(eye.y + travel * ray.y / level, 0.01, heights[i] - 0.01)
		var candidate := FloorPlane.world_at(origin + heading * travel, y)
		var direction := eye.direction_to(candidate)
		var angle := ray.angle_to(direction)
		if angle >= best or candidate.distance_to(eye) > reach:
			continue
		# The corrected ray must hit this cylinder first. Never grapple through a nearer one.
		var contact := ray_distance(i, eye, direction)
		if (
			not is_finite(contact)
			or contact > reach
			or contact > aim_distance(eye, direction) + 0.001
		):
			continue
		best = angle
		point = eye + direction * contact
	return point
