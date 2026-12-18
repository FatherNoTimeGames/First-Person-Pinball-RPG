extends Node3D
## Coordinate the single-grapple room, horizontal glide, camera and sound.
const TARGETS = preload("res://enemies/targets.tscn")
const FloorPlane = preload("res://player/floor_plane.gd")
@export_range(0.5, 3.0, 0.05) var eye_height := 1.65
@export var start := Vector2(3.0, 0.0)
## Angular margin outside a visible cylinder. Zero disables near-miss correction.
@export_range(0.0, 8.0, 0.25) var aim_assist_degrees := 2.25
var targets
@onready var chamber = $Chamber
@onready var glide = $Glide
@onready var sling = $Grapple
@onready var corrections = $Corrections
@onready var controls = $Controls
@onready var view: Camera3D = $View
@onready var hud = $Overlay/Instruments
@onready var feedback = $Feedback


func _ready() -> void:
	targets = TARGETS.instantiate()
	add_child(targets)
	sling.setup(glide, eye_height, targets)
	corrections.motion = glide
	corrections.rig = sling
	corrections.room = chamber
	controls.trigger.connect(_trigger)
	controls.launch_requested.connect(sling.launch)
	sling.launched.connect(controls.end_windup)
	controls.retract_requested.connect(_cut)
	controls.side_pull.connect(corrections.pull)
	controls.hop_requested.connect(_hop)
	glide.hopped.connect(feedback.hop)
	glide.landed.connect(feedback.land)
	controls.reset_requested.connect(reset_room)
	controls.interrupted.connect(_interrupt)
	sling.latched.connect(feedback.latch)
	sling.dropped.connect(_dropped)
	sling.loaded.connect(feedback.full)
	sling.launched.connect(feedback.launch)
	glide.bounced.connect(_rebound)
	hud.lab = self
	reset_room()


func reset_room() -> void:
	controls.reset_feet()
	sling.cut()
	corrections.reset()
	glide.reset(chamber.dimensions.z, chamber.dimensions.x, start, chamber.field)
	targets.reset(glide)
	controls.angles = Vector2.ZERO
	_place_view()


func _interrupt() -> void:
	glide.cancel_hop()
	corrections.reset()
	sling.interrupt()


func _dropped() -> void:
	controls.end_windup()
	corrections.reset()
	feedback.drop()


func _hop(direction: Vector2) -> void:
	var facing := Vector2.RIGHT.rotated(-deg_to_rad(controls.angles.y))
	if sling.launching():
		facing = sling.line.heading
	glide.start_hop(direction, facing)


func _rebound() -> void:
	feedback.rebound()


func _cut() -> void:
	if sling.charging():
		controls.guard_steering()
	corrections.reset()
	sling.cut()


func _trigger(down: bool) -> void:
	if sling.side_active() or sling.launching():
		return
	if down:
		corrections.reset()
		_place_view()
		sling.press(aim_point())
		if sling.charging() and not controls.winding:
			controls.begin_windup()
	else:
		sling.release()


func aim_point() -> Vector3:
	var hit: Vector3 = sling.pick(
		chamber, view.position, -view.basis.z, aim_assist_degrees, sling.max_anchor_distance
	)
	return hit if sling.can_reach(hit) else Vector3.INF


func _physics_process(delta: float) -> void:
	controls.step(delta)
	var lean: float = controls.read_feet(sling.charging())
	corrections.advance(delta)
	sling.advance(delta, lean)
	targets.display()
	_place_view()


func _place_view() -> void:
	view.position = FloorPlane.world_at(glide.point, eye_height)
	view.rotation_degrees = Vector3(controls.angles.x, controls.angles.y, 0)
