extends RefCounted
## Live play and trajectory prediction each own two independent skaters.
const Glide = preload("res://player/glide.gd")
const Field = preload("res://room/bumper_field.gd")
const PlaneXZ = preload("res://player/floor_plane.gd")
var bodies: Array[Glide] = []
var masses := Vector2.ZERO
var restitution := 0.50
var shapes: Field


func _init(parent: Node) -> void:
	for i in 2:
		var body := Glide.new()
		parent.add_child(body)
		bodies.append(body)


func reset(player: Glide, settings) -> void:
	var size := player.field.size
	shapes = Field.new(size)
	masses = Vector2(settings.light_kg, settings.heavy_kg)
	restitution = settings.contact_rebound
	for i in 2:
		var body := bodies[i]
		body.body_radius = settings.radius
		body.drag = settings.coasting_drag
		body.stop_speed = 0.0005
		body.rebound_retention = player.rebound_retention
		body.bumper_rebound = player.bumper_rebound
		body.bumper_reset_seconds = player.bumper_reset_seconds
		var start: Vector2 = (
			settings.right_start if (i == 1) != settings.swap_sides else settings.left_start
		)
		body.reset(size.z, size.x, start, player.field)
		shapes.centers.append(body.point)
		shapes.radii.append(body.body_radius)
		shapes.heights.append(settings.target_height)


func copy_from(other) -> void:
	masses = other.masses
	restitution = other.restitution
	for i in 2:
		bodies[i].copy_prediction_state(other.bodies[i])


func pick(eye: Vector3, ray: Vector3) -> float:
	for i in 2:
		shapes.centers[i] = bodies[i].point
	return shapes.aim_distance(eye, ray)


func surface_id(hit: Vector3) -> int:
	var point := PlaneXZ.project(hit)
	for i in 2:
		var d := point.distance_to(bodies[i].point)
		if (
			hit.y >= -0.0001
			and hit.y <= shapes.heights[i] + 0.0001
			and d <= bodies[i].body_radius + 0.0001
		):
			return i
	return -1


## Resolve the relative sweep, including hops and bodies moving into a stopped player.
## Return a normal pointing from the second body to the first at first touch.
static func _normal(before: Vector2, after: Vector2, radius: float) -> Vector2:
	var delta := after - before
	var closing := -before.dot(delta)
	var a := delta.length_squared()
	var c := before.length_squared() - radius * radius
	if c <= 0.0:
		if closing <= 0.0 and after.length_squared() >= radius * radius - 0.00001:
			return Vector2.ZERO
		return before.normalized() if not before.is_zero_approx() else Vector2.RIGHT
	if closing <= 0.0 or a < 1e-12:
		return Vector2.ZERO
	var disc := closing * closing - a * c
	if disc < 0.0:
		return Vector2.ZERO
	var fraction := c / (closing + sqrt(disc))
	if fraction > 1.0:
		return Vector2.ZERO
	return (before + delta * fraction).normalized()


static func _separate(body: Glide, normal: Vector2, distance: float) -> float:
	if distance <= 0.000001:
		return 0.0
	var allowed := clampf(body._contact(body.point, normal, distance).x, 0.0, distance)
	body.point += normal * allowed
	return allowed


func _collide(a: Glide, b: Glide, previous: Vector2, share: float) -> bool:
	var radius := a.body_radius + b.body_radius
	var relative := a.point - b.point
	var normal := _normal(previous, relative, radius)
	if normal.is_zero_approx():
		return false
	# Inverse mass shares keep the sum of the two impulses zero.
	var speed := (b.velocity - a.velocity).dot(normal)
	if speed > 0.0:
		var kick := (1.0 + restitution) * speed * normal
		a.velocity += kick * share
		b.velocity -= kick * (1.0 - share)
	var depth := maxf(0.0, radius - relative.dot(normal))
	var moved := _separate(a, normal, depth * share)
	var other := _separate(b, -normal, depth - moved)
	_separate(a, normal, depth - moved - other)
	if a.hopping():
		a._land()
	return speed > 0.0


func step(player: Glide, from: Vector2, kg: float, dt: float, braced := false) -> bool:
	var a := bodies[0]
	var b := bodies[1]
	var left := a.point
	var right := b.point
	if not a.at_rest():
		a.step(dt)
	else:
		a.advance_clock(dt)
	if not b.at_rest():
		b.step(dt)
	else:
		b.advance_clock(dt)
	_collide(a, b, left - right, masses.y / (masses.x + masses.y))
	var hit := _collide(player, a, from - left, 0.0 if braced else masses.x / (kg + masses.x))
	if _collide(player, b, from - right, 0.0 if braced else masses.y / (kg + masses.y)):
		hit = true
	# Resolving the player can move one target into its neighbour. Only
	# iterate crowded contacts, leaving ordinary passes a single sweep.
	for pass_index in 4:
		if (
			a.point.distance_to(b.point) >= a.body_radius + b.body_radius - 0.0001
			and player.point.distance_to(a.point) >= player.body_radius + a.body_radius - 0.0001
			and player.point.distance_to(b.point) >= player.body_radius + b.body_radius - 0.0001
		):
			break
		_collide(a, b, a.point - b.point, masses.y / (masses.x + masses.y))
		if _collide(
			player, a, player.point - a.point, 0.0 if braced else masses.x / (kg + masses.x)
		):
			hit = true
		if _collide(
			player, b, player.point - b.point, 0.0 if braced else masses.y / (kg + masses.y)
		):
			hit = true
	if hit and not braced:
		player.bounced.emit()
	return hit


## End the long free-glide guide at a predicted contact. Extrapolate coasting
## bodies up to their first static collision and refresh as they rebound.
func coast_end(player: Glide) -> Vector2:
	var end := player.forecast(player.velocity)
	var path := end - player.point
	var span := path.length()
	if span < 0.0001:
		return end
	var direction := path / span
	var speed := player.velocity.length()
	for body in bodies:
		var radius := body.body_radius + player.body_radius
		var offset := body.point - player.point
		if body.at_rest():
			var along := offset.dot(direction)
			var d := radius * radius - direction.cross(offset) ** 2
			if along > 0 and d >= 0:
				span = minf(span, maxf(0.0, along - sqrt(d)))
			continue
		var v := body.velocity.length()
		var heading := body.velocity / v
		var stop := body.forecast(body.velocity).distance_to(body.point)
		var will_bounce := stop + 0.001 < body._distance(v, body.stop_speed)
		# Short segments approximate relative motion under different drag settings.
		var before := -offset
		var prior := 0.0
		for j in range(1, 65):
			var time := j * 0.125
			var travel := minf(span, player._distance(speed, player._speed_after(speed, time)))
			var target_run := minf(stop, body._distance(v, body._speed_after(v, time)))
			var after := direction * travel - offset - heading * target_run
			var normal := _normal(before, after, radius)
			if not normal.is_zero_approx():
				var chord := after - before
				var fraction := (
					(normal * radius - before).dot(chord) / maxf(0.0000001, chord.length_squared())
				)
				span = lerpf(prior, travel, clampf(fraction, 0, 1))
				break
			if travel >= span or (target_run >= stop and will_bounce):
				break
			prior = travel
			before = after
	return player.point + direction * span
