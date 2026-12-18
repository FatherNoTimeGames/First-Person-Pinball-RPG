extends Node3D
## Comparison room. Keep the original chamber, horizontal glide, camera and sound.
const FloorPlane = preload("res://player/floor_plane.gd")
@export_range(0.5, 3.0, 0.05) var eye_height := 1.65
@export var start := Vector2(3.0, 0.0)
@onready var chamber = $Chamber
@onready var glide = $Glide
@onready var sling = $Grapple
@onready var corrections = $Corrections
@onready var controls = $Controls
@onready var view: Camera3D = $View
@onready var hud = $Overlay/Instruments
@onready var feedback = $Feedback


func _ready() -> void:
	sling.setup(glide, eye_height)
	corrections.motion = glide
	corrections.rig = sling
	corrections.room = chamber
	controls.trigger.connect(_trigger)
	controls.retract_requested.connect(_cut)
	controls.side_pull.connect(corrections.pull)
	controls.flicked.connect(corrections.dash)
	controls.reset_requested.connect(reset_room)
	controls.interrupted.connect(_interrupt)
	sling.latched.connect(feedback.latch.bind(1))
	sling.dropped.connect(_dropped)
	sling.loaded.connect(feedback.full.bind(1))
	sling.launched.connect(feedback.launch)
	glide.bounced.connect(_rebound)
	hud.lab = self
	reset_room()


func reset_room() -> void:
	sling.cut()
	corrections.reset()
	glide.reset(chamber.dimensions.z, chamber.dimensions.x, start, chamber.field)
	controls.angles = Vector2.ZERO
	_place_view()


func _interrupt() -> void:
	corrections.reset()
	sling.interrupt()


func _dropped() -> void:
	corrections.reset()
	feedback.drop(1)


func _rebound() -> void:
	corrections.stop_dash()
	feedback.rebound()


func _cut(index: int) -> void:
	if index == 1:
		corrections.reset()
		sling.cut()


func _trigger(index: int, down: bool) -> void:
	if index != 1 or sling.side_active() or sling.launching():
		return
	if down:
		corrections.reset()
		_place_view()
		sling.press(aim_point())
	else:
		sling.release(controls.lean)


func aim_point() -> Vector3:
	var hit: Vector3 = chamber.hit(view.position, -view.basis.z)
	return hit if sling.can_reach(hit) else Vector3.INF


func _physics_process(delta: float) -> void:
	controls.step(delta)
	if sling.charging() or sling.launching():
		controls.guard_steering()
	corrections.advance(delta)
	sling.advance(delta, controls.lean)
	_place_view()


func _place_view() -> void:
	view.position = FloorPlane.world_at(glide.point, eye_height)
	view.rotation_degrees = Vector3(controls.angles.x, controls.angles.y, 0)
