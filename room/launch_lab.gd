extends Node3D
## Phase 1 coordinator. Input, planar motion, cable state and presentation stay separate.
const ElasticLaunch = preload("res://player/elastic_launch.gd")
const FloorPlane = preload("res://player/floor_plane.gd")
@export_range(0.5, 3.0, 0.05) var eye_height: float = 1.65
@export var start := Vector2(3.0, 0.0)
var impacts := 0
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
	controls.trigger.connect(_trigger)
	controls.reset_requested.connect(reset_room)
	controls.interrupted.connect(sling.cancel_inputs)
	sling.launched.connect(_launch)
	sling.latched.connect(feedback.latch)
	sling.dropped.connect(feedback.drop)
	sling.loaded.connect(feedback.full)
	glide.bounced.connect(_rebound)
	hud.lab = self
	reset_room()


func reset_room() -> void:
	pull = null
	pull_time = 0.0
	sling.reset()
	glide.reset(chamber.dimensions.z, chamber.dimensions.x, start)
	sling.bounds = glide.bounds
	controls.angles = Vector2.ZERO
	impacts = 0
	_place_view()
	hud.clear_notice()


func _trigger(index: int, down: bool) -> void:
	if not at_rest():
		return  # The swing while moving belongs to Phase 2.
	if down:
		_place_view()
		sling.press(index, aim_point())
	else:
		sling.release(index)


func aim_point() -> Vector3:
	return chamber.hit(view.position, -view.basis.z)


func at_rest() -> bool:
	return pull == null and glide.at_rest()


func forecast() -> Vector2:
	if pull == null and not glide.at_rest():
		return glide.forecast(glide.velocity)
	var path: ElasticLaunch = pull if pull != null else sling.solution()
	return glide.forecast_from(path.positions[-1], path.velocities[-1])


func _launch(path: ElasticLaunch) -> void:
	impacts = 0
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
			sling.lines[i].tension = tension[i]
		if pull_time >= pull.duration():
			sling.reset()
			pull = null
	else:
		sling.step(delta)
	glide.step(remaining)
	_place_view()


func _place_view() -> void:
	view.position = FloorPlane.world_at(glide.point, eye_height)
	sling.origin = view.position
	view.rotation_degrees = Vector3(controls.angles.x, controls.angles.y, 0)
