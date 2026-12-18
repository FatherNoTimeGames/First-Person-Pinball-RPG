extends RefCounted
## Two massless, elastic cables on a floor-constrained body. A short, deterministic
## trajectory supplies both the prediction and the actual motion out of the brace.
const CableRoute = preload("res://player/cable_route.gd")
const BumperField = preload("res://room/bumper_field.gd")
const FloorPlane = preload("res://player/floor_plane.gd")
const DT := 1.0 / 240.0
const MAX_TIME := 2.0

var positions := PackedVector2Array()
var velocities := PackedVector2Array()
var loads := PackedVector2Array()
var energy_joules := 0.0
var drop_times := Vector2(INF, INF)
var _routes: Array[CableRoute] = [CableRoute.new(), CableRoute.new()]
var _field: BumperField
var _reach: float
var _anchors: Array[Vector3] = []
var _rest := Vector2.ZERO
var _stiffness := Vector2.ZERO
var _load := Vector2.ZERO
var _height: float
var _rated_force: float
var _mass: float


func _init(
	origin: Vector3,
	lines: Array,
	bounds: Rect2,
	mass: float,
	rating: float,
	strain: float,
	field: BumperField = null,
	body_radius := 0.0,
	reach := INF
) -> void:
	_height = origin.y
	_field = field
	_reach = reach
	_mass = mass
	_rated_force = rating
	# F = EA * (length / rest_length - 1). Both winches reel the same material.
	var axial_rigidity := rating / strain
	for i in 2:
		var line = lines[i]
		_anchors.append(line.anchor)
		if not line.attached or line.tension <= 0.0:
			continue
		_routes[i].copy_from(line.route)
		_routes[i].update(line.anchor, origin, field)
		var length := _routes[i].length
		var force: float = line.tension * rating
		_rest[i] = length / (1.0 + force / axial_rigidity)
		_stiffness[i] = axial_rigidity / maxf(_rest[i], 0.001)
		energy_joules += 0.5 * force * (length - _rest[i])
	_integrate(FloorPlane.project(origin), bounds, field, body_radius)


func _acceleration(p: Vector2) -> Vector2:
	var force := Vector2.ZERO
	var eye := FloorPlane.world_at(p, _height)
	for i in 2:
		if _stiffness[i] <= 0.0:
			continue
		var route := _routes[i]
		route.update(_anchors[i], eye, _field)
		var length := route.length
		if length > _reach:
			_stiffness[i] = 0.0
			_load[i] = 0.0
			drop_times[i] = positions.size() * DT
			continue
		var tension := _stiffness[i] * maxf(0.0, length - _rest[i])
		_load[i] = tension / _rated_force
		if tension > 0.0:
			force += route.inward * tension
	# The floor reacts against the vertical component. Keep the horizontal magnitude.
	return force / _mass


func _integrate(point: Vector2, bounds: Rect2, field: BumperField, body_radius: float) -> void:
	var v := Vector2.ZERO
	var a := _acceleration(point)
	positions.append(point)
	velocities.append(v)
	loads.append(_load)
	for tick in int(MAX_TIME / DT):
		# Shed both lines when net work stops being positive, or at the first impact.
		if a.length_squared() < 0.000001 or (tick > 0 and v.dot(a) <= 0.0):
			break
		# Velocity Verlet. Clip this substep to the first obstacle before handing off to glide.
		var travel := v * DT + 0.5 * a * DT * DT
		var fraction := 1.0
		if field and travel.length_squared() > 0.0:
			var hit := field.sweep(point, travel.normalized(), body_radius, travel.length())
			fraction = minf(1.0, hit.x / travel.length())
		for axis in 2:
			if travel[axis] > 0.0:
				fraction = minf(fraction, (bounds.end[axis] - point[axis]) / travel[axis])
			elif travel[axis] < 0.0:
				fraction = minf(fraction, (bounds.position[axis] - point[axis]) / travel[axis])
		point = (point + travel * fraction).clamp(bounds.position, bounds.end)
		var next_a := _acceleration(point)
		v += (a + next_a) * (0.5 * DT * fraction)
		a = next_a
		positions.append(point)
		velocities.append(v)
		loads.append(_load)
		if fraction < 1.0:
			break


func duration() -> float:
	return (positions.size() - 1) * DT


func sample(values: PackedVector2Array, time: float) -> Vector2:
	var frame := time / DT
	var i := floori(frame)
	if i >= values.size() - 1:
		return values[-1]
	return values[i].lerp(values[i + 1], frame - i)
