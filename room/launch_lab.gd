extends Node3D
## Phase 1 coordinator. Input, planar motion, cable state and presentation stay separate.
const FloorPlane = preload("res://player/floor_plane.gd")
@export_range(0.5, 3.0, 0.05) var eye_height: float = 1.65
@export var start := Vector2(3.0, 0.0)
var impacts := 0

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
	sling.reset()
	glide.reset(chamber.dimensions.z, chamber.dimensions.x, start)
	sling.origin = glide.point
	controls.angles = Vector2.ZERO
	impacts = 0
	_place_view()
	hud.clear_notice()


func _trigger(index: int, down: bool) -> void:
	if not glide.at_rest():
		return  # The swing while moving belongs to Phase 2.
	if down:
		_place_view()
		sling.press(index, aim_point())
	else:
		sling.release(index)


func aim_point() -> Vector3:
	return chamber.hit(view.position, -view.basis.z)


func _launch(v: Vector2) -> void:
	impacts = 0
	glide.velocity = v
	feedback.launch()
	hud.notify("RELEASE")


func _rebound() -> void:
	impacts += 1
	feedback.rebound()
	hud.notify("REBOUND")


func _physics_process(delta: float) -> void:
	controls.step(delta)
	sling.step(delta)
	glide.step(delta)
	sling.origin = glide.point
	_place_view()


func _place_view() -> void:
	view.position = FloorPlane.world_at(glide.point, eye_height)
	view.rotation_degrees = Vector3(controls.angles.x, controls.angles.y, 0)
