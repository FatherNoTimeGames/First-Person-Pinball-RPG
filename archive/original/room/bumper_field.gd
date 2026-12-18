@tool
extends RefCounted
## One layout for the chamber mesh, aim ray, map and swept player disc.
const FloorPlane = preload("res://player/floor_plane.gd")
var centers := PackedVector2Array()
var radius: float
var height: float


func _init(pairs: PackedVector2Array, size: Vector3, r: float, h: float) -> void:
	radius = r
	height = minf(h, size.y)
	# Omit a whole pair if an Inspector edit leaves too little clearance for a body.
	var clearance := radius + 1.05
	var interior := Rect2(0, 0, size.z, size.x * 0.5).grow(-clearance)
	for p in pairs:
		if not interior.has_point(p):
			continue
		var clear := true
		for center in centers:
			if center.distance_to(p) < 2.0 * clearance:
				clear = false
				break
		if clear:
			centers.append(Vector2(p.x, -p.y))
			centers.append(p)


## Direction must be unit length. Return travel distance and outward normal.
## A point touching a bumper can still leave or slide past it.
func sweep(at: Vector2, direction: Vector2, padding := 0.0, limit := INF) -> Vector3:
	var best := Vector3(INF, 0, 0)
	var r := radius + padding
	for center in centers:
		var offset := center - at
		var forward := offset.dot(direction)
		if forward <= 0.000001 or forward > limit + r:
			continue
		var lateral := offset.cross(direction)
		if absf(lateral) >= r:
			continue
		var distance := maxf(0.0, forward - sqrt(r * r - lateral * lateral))
		if distance < best.x and distance <= limit:
			var normal := (direction * distance - offset).normalized()
			best = Vector3(distance, normal.x, normal.y)
	return best


## Intersect the actual cylinder, without the player's collision margin.
func aim_distance(eye: Vector3, ray: Vector3) -> float:
	var start := 0.0
	if eye.y > height:
		if ray.y >= 0.0:
			return INF
		start = (height - eye.y) / ray.y
	var origin := FloorPlane.project(eye + ray * start)
	if start > 0.0:
		for center in centers:
			if origin.distance_squared_to(center) <= radius * radius:
				return start
	var flat := FloorPlane.project(ray)
	if flat.length_squared() < 0.0000001:
		return INF
	var distance := start + sweep(origin, flat.normalized()).x / flat.length()
	if is_inf(distance):
		return INF
	var y := eye.y + ray.y * distance
	return distance if y >= 0.0 and y <= height else INF
