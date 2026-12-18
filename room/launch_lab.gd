extends Node3D
## Launch and swing coordinator. Input, planar motion, cable state and presentation stay separate.
const Swing = preload("res://player/swing.gd")
const ElasticLaunch = preload("res://player/elastic_launch.gd")
const FloorPlane = preload("res://player/floor_plane.gd")
@export_range(0.5, 3.0, 0.05) var eye_height: float = 1.65
@export var start := Vector2(3.0, 0.0)
@export var swing: Swing = preload("res://player/swing_defaults.tres")
var impacts := 0
var catch_speed := 0.0
var release_speed := 0.0
var pull: ElasticLaunch
var pull_time := 0.0

@onready var chamber = $Chamber
@onready var glide = $Glide
@onready var sling = $Slingshot
@onready var controls = $Controls
@onready var view: Camera3D = $View
@onready var hud = $Overlay/Instruments
@onready var feedback = $Feedback


func _ready() -> void:
	# Keep working state private to each room while exposing the preset in the editor.
	swing = swing.duplicate() if swing != null else Swing.new()
	controls.trigger.connect(_trigger)
	controls.retract_requested.connect(_retract)
	controls.can_retract = can_retract
	controls.reset_requested.connect(reset_room)
	controls.interrupted.connect(sling.cancel_inputs)
	sling.launched.connect(_launch)
	sling.latched.connect(feedback.latch)
	sling.dropped.connect(_on_drop)
	sling.loaded.connect(feedback.full)
	glide.bounced.connect(_rebound)
	hud.lab = self
	reset_room()


func reset_room() -> void:
	pull = null
	pull_time = 0.0
	sling.reset()
	glide.reset(chamber.dimensions.z, chamber.dimensions.x, start, chamber.field)
	sling.bounds = glide.bounds
	sling.field = glide.field
	sling.body_radius = glide.body_radius
	controls.angles = Vector2.ZERO
	impacts = 0
	catch_speed = 0.0
	release_speed = 0.0
	_place_view()
	hud.clear_notice()


func _trigger(index: int, down: bool) -> void:
	if pull != null:
		return  # Both winches are occupied until the standstill pull finishes.
	sling.set_flight(not glide.at_rest())
	var was_swinging: bool = sling.swinging()
	if down:
		_place_view()
		sling.press(index, aim_point())
	else:
		sling.release(index)
	if not was_swinging and sling.swinging():
		catch_speed = glide.velocity.length()
		release_speed = 0.0


func can_retract(index: int) -> bool:
	if pull != null:
		return false
	return sling.lines[index].attached or (index == 1 and at_rest() and sling.lines[0].attached)


func _retract(index: int) -> void:
	if not can_retract(index):
		return
	sling.set_flight(not glide.at_rest())
	sling.retract(index)


func _on_drop(index: int) -> void:
	feedback.drop(index)
	if sling.in_flight and not sling.swinging():
		release_speed = glide.velocity.length()


func aim_point() -> Vector3:
	var hit: Vector3 = chamber.hit(view.position, -view.basis.z)
	return hit if sling.can_reach(hit) else Vector3.INF


func at_rest() -> bool:
	return pull == null and glide.at_rest()


func forecast() -> Vector2:
	if pull == null and not glide.at_rest():
		return glide.forecast(glide.velocity)
	var path: ElasticLaunch = pull if pull != null else sling.solution()
	return glide.forecast_from(path.positions[-1], path.velocities[-1])


func _launch(path: ElasticLaunch) -> void:
	impacts = 0
	catch_speed = 0.0
	release_speed = 0.0
	pull = path
	pull_time = 0.0
	feedback.launch()
	hud.notify("RELEASE")


func _rebound() -> void:
	impacts += 1
	feedback.rebound()
	hud.notify("REBOUND")


func _physics_process(delta: float) -> void:
	controls.step(delta)
	var remaining := delta
	if pull != null:
		var dt := minf(remaining, pull.duration() - pull_time)
		pull_time += dt
		remaining -= dt
		glide.point = pull.sample(pull.positions, pull_time)
		glide.velocity = pull.sample(pull.velocities, pull_time)
		var tension := pull.sample(pull.loads, pull_time)
		for i in 2:
			var line = sling.lines[i]
			line.tension = tension[i]
			if line.attached:
				line.route.update(
					line.anchor, FloorPlane.world_at(glide.point, eye_height), glide.field
				)
				if pull_time >= pull.drop_times[i]:
					sling.detach(i)
		if pull_time >= pull.duration():
			sling.reset()
			pull = null
	else:
		sling.set_flight(not glide.at_rest())
		sling.step(delta)
	if sling.swinging():
		swing.advance(glide, sling, remaining)
	else:
		glide.step(remaining)
	sling.set_flight(pull == null and not glide.at_rest())
	_place_view()


func _place_view() -> void:
	view.position = FloorPlane.world_at(glide.point, eye_height)
	sling.origin = view.position
	view.rotation_degrees = Vector3(controls.angles.x, controls.angles.y, 0)
