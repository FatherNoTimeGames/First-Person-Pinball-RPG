extends RefCounted
## A rope from the original latch to the player, with frictionless cylindrical guides.
## Only the last tangent moves. Earlier contacts keep their winding until unwound.
const FloorPlane = preload("res://player/floor_plane.gd")
const BumperField = preload("res://room/bumper_field.gd")
const EPS := 0.0001


class Bend:
	var index: int
	var sense: float
	var entry: Vector2
	var leaving: Vector2
	var angle := 0.0
	var prefix: float

	func copy() -> Bend:
		var result := Bend.new()
		result.index = index
		result.sense = sense
		result.entry = entry
		result.leaving = leaving
		result.angle = angle
		result.prefix = prefix
		return result


var bends: Array[Bend] = []
var length := 0.0
var lead := Vector3.ZERO
var inward := Vector2.ZERO
var fixed_span := 0.0
var _root := Vector2.ZERO
var _lip := Vector2.INF
var _lip_length := 0.0


func copy_from(source) -> void:
	bends.clear()
	for bend in source.bends:
		bends.append(bend.copy())


## Signed radius selects one of the common tangents. A point has radius zero.
func _tangent(delta: Vector2, difference: float) -> Vector2:
	var dist := delta.length()
	var angle := asin(clampf(difference / maxf(dist, EPS), -1.0, 1.0))
	return delta.rotated(angle) / maxf(dist, EPS)


## Keep the continuous angle through a half turn. Reversing through zero frees the guide.
func _turn(bend: Bend, center: Vector2, to: Vector2) -> void:
	var arc := (bend.entry - center).angle_to(to - center) * bend.sense
	bend.angle += wrapf(arc - bend.angle, -PI, PI)
	bend.leaving = to


## Find the first obstruction on the free segment. Clip above the top before testing.
func _blocker(a: Vector2, b: Vector2, start_y: float, end_y: float, field: BumperField) -> int:
	var span := a.distance_to(b)
	if span < EPS:
		return -1
	var dir := (b - a) / span
	var best := INF
	var index := -1
	for i in field.centers.size():
		if not bends.is_empty() and bends[-1].index == i:
			continue
		var height := field.heights[i]
		if minf(start_y, end_y) > height:
			continue
		var r := field.radii[i] - EPS
		var lo := 0.0
		var hi := span
		if start_y > height:
			lo = span * (start_y - height) / (start_y - end_y)
		elif end_y > height:
			hi = span * (height - start_y) / (end_y - start_y)
		var offset := field.centers[i] - a
		var forward := dir.dot(offset)
		if forward + r <= lo or forward - r >= hi:
			continue
		var side := absf(dir.cross(offset))
		if side >= r:
			continue
		var half := sqrt(r * r - side * side)
		var near := maxf(lo, forward - half)
		if near < minf(hi, forward + half) and near < best:
			index = i
			best = near
	return index


func _wrap(i: int, player: Vector2, field: BumperField) -> void:
	var center := field.centers[i]
	var radius := field.radii[i]
	var prev: Bend = null if bends.is_empty() else bends[-1]
	var start := prev.leaving if prev else _root
	var bend := Bend.new()
	bend.index = i
	bend.sense = 1.0 if (player - start).cross(center - start) >= 0.0 else -1.0
	var base := field.centers[prev.index] if prev else _root
	var previous_radius := field.radii[prev.index] if prev else 0.0
	var signed := prev.sense * previous_radius if prev else 0.0
	var radius_dir := _tangent(center - base, signed - bend.sense * radius).orthogonal()
	bend.entry = center + radius_dir * (bend.sense * radius)
	if prev:
		_turn(prev, base, base + radius_dir * signed)
		start = prev.leaving
		bend.prefix = prev.prefix + previous_radius * prev.angle
	elif absf(center.distance_to(start) - radius) < EPS:
		# A grapple fired directly into this cylinder starts its arc at the latch.
		bend.entry = start
	bend.prefix += start.distance_to(bend.entry)
	bends.append(bend)


## A line falling onto a cap slides over its player-facing lip. Above the cap
## the cable is clear of every cylinder. The remaining segment can still wrap.
func _top_edge(player: Vector2, height: float, eye_y: float, field: BumperField) -> int:
	var span := _root.distance_to(player)
	if span < EPS:
		return -1
	var dir := (player - _root) / span
	for i in field.centers.size():
		var top := field.heights[i]
		if height < top or eye_y >= top:
			continue
		var crossing := span * (height - top) / (height - eye_y)
		var center := field.centers[i]
		var radius := field.radii[i]
		if center.distance_to(_root + dir * crossing) >= radius - EPS:
			continue
		var offset := center - _root
		var half := sqrt(maxf(0.0, radius ** 2 - offset.cross(dir) ** 2))
		_lip = _root + dir * (offset.dot(dir) + half)
		return i
	return -1


func update(anchor: Vector3, eye: Vector3, field: BumperField) -> void:
	var player := FloorPlane.project(eye)
	_root = FloorPlane.project(anchor)
	var height := anchor.y
	_lip = Vector2.INF
	_lip_length = 0.0
	if field and height > eye.y:
		var lip_index := _top_edge(player, height, eye.y, field)
		if lip_index >= 0:
			_root = _lip
			var top := field.heights[lip_index]
			_lip_length = anchor.distance_to(FloorPlane.world_at(_lip, top))
			height = top
			if not bends.is_empty() and bends[0].index == lip_index:
				bends.pop_front()
	var last := _root
	var prefix := 0.0
	if field:
		# An unwind can reveal another contact in the same substep.
		for attempt in range(2 * field.centers.size() + 2):
			var y := height
			last = _root
			prefix = 0.0
			if not bends.is_empty():
				var bend := bends[-1]
				var center := field.centers[bend.index]
				var signed := bend.sense * field.radii[bend.index]
				var tangent := _tangent(player - center, signed)
				_turn(bend, center, center + tangent.orthogonal() * signed)
				if bend.angle <= 0.0:
					bends.pop_back()
					continue
				last = bend.leaving
				prefix = bend.prefix + bend.angle * field.radii[bend.index]
				y = lerpf(height, eye.y, prefix / (prefix + last.distance_to(player)))
				if y > field.heights[bend.index] + EPS:
					bends.pop_back()
					continue
			var blocker := _blocker(last, player, y, eye.y, field)
			if blocker < 0:
				break
			_wrap(blocker, player, field)
	var horizontal := prefix + last.distance_to(player)
	var rise := height - eye.y
	var span := sqrt(horizontal * horizontal + rise * rise)
	length = _lip_length + span
	fixed_span = prefix
	inward = player.direction_to(last) * (horizontal / maxf(span, EPS))
	var lead_y := height - rise * prefix / maxf(horizontal, EPS)
	lead = FloorPlane.world_at(last, lead_y)


## Sample arcs for the overhead view only. Physics always uses the exact arc length.
func map_path(anchor: Vector3, player: Vector2, field: BumperField) -> PackedVector2Array:
	var path := PackedVector2Array([FloorPlane.project(anchor)])
	if _lip.is_finite():
		path.append(_lip)
	for bend in bends:
		var center := field.centers[bend.index]
		var steps := maxi(1, ceili(10.0 * bend.angle))
		for j in steps + 1:
			var angle := bend.sense * bend.angle * float(j) / steps
			path.append(center + (bend.entry - center).rotated(angle))
	path.append(player)
	return path


## For a moving latch either end can wrap or unwind. Solve the enemy end
## against the previous player position first, then the player end as usual.
func _reverse(origin: Vector2, field: BumperField) -> void:
	bends.reverse()
	var distance := 0.0
	for bend in bends:
		var old_entry := bend.entry
		bend.entry = bend.leaving
		bend.leaving = old_entry
		bend.sense = -bend.sense
		bend.prefix = distance + origin.distance_to(bend.entry)
		distance = bend.prefix + bend.angle * field.radii[bend.index]
		origin = bend.leaving


func update_moving(anchor: Vector3, eye: Vector3, field: BumperField) -> void:
	if field and not bends.is_empty():
		_reverse(FloorPlane.project(eye), field)
		update(eye, anchor, field)
		_reverse(FloorPlane.project(anchor), field)
	update(anchor, eye, field)


func at_anchor(anchor: Vector3) -> Vector2:
	if bends.is_empty():
		return -inward
	return FloorPlane.project(anchor).direction_to(bends[0].entry) * inward.length()
