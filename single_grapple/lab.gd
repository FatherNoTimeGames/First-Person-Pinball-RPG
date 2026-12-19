extends Node3D
## Coordinate the single-grapple room, horizontal glide, camera and sound.
signal movement_cut
signal enemy_released
const TARGETS = preload("res://enemies/targets.tscn")
const FloorPlane = preload("res://player/floor_plane.gd")
@export_range(0.5, 3.0, 0.05) var eye_height := 1.65
@export var start := Vector2(3.0, 0.0)
## Angular margin outside a visible cylinder. Zero disables near-miss correction.
@export_range(0.0, 8.0, 0.25) var aim_assist_degrees := 1.5
@export_range(1.0, 5.0, 0.25) var enemy_margin_multiplier := 2.0
var targets
var lock = preload("res://single_grapple/aim_lock.gd").new()
@onready var pace = $Pace
@onready var look = $Look
@onready var chamber = $Chamber
@onready var glide = $Glide
@onready var sling = $Grapple
@onready var corrections = $Corrections
@onready var controls = $Controls
@onready var view: Camera3D = $View
@onready var hud = $Overlay/Instruments
@onready var feedback = $Feedback
@onready var tutorial = $Overlay/Tutorial


func _ready() -> void:
	targets = TARGETS.instantiate()
	add_child(targets)
	sling.setup(glide, eye_height, targets)
	corrections.motion = glide
	corrections.rig = sling
	corrections.room = chamber
	controls.trigger.connect(_trigger)
	controls.enemy_reel.connect(_reel_enemy)
	controls.drop_requested.connect(_release_enemy)
	sling.enemy_dropped.connect(_enemy_dropped)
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
	pace.accent.connect(feedback.slowdown)
	hud.lab = self
	tutorial.setup(self)
	reset_room()


func reset_room() -> void:
	look.reset()
	lock.clear()
	controls.reset_feet()
	sling.drop_enemy()
	sling.cut()
	corrections.reset()
	glide.reset(chamber.dimensions.z, chamber.dimensions.x, start, chamber.field)
	targets.reset(glide)
	pace.reset()
	controls.angles = Vector2.ZERO
	_place_view()


func _interrupt() -> void:
	glide.cancel_hop()
	corrections.reset()
	sling.interrupt()


func _dropped() -> void:
	lock.clear()
	pace.refresh(sling)
	look.reset()
	controls.end_windup()
	corrections.reset()
	feedback.drop()


func _enemy_dropped() -> void:
	controls.end_tow()
	lock.clear()
	look.reset()
	pace.refresh(sling)
	feedback.drop()


func _reel_enemy(down: bool) -> void:
	if sling.enemy_line != null:
		sling.enemy_line.reeling = down
		look.reset()
		sling.aim_enemy(controls.angles)


func _hop(direction: Vector2) -> void:
	var facing := Vector2.RIGHT.rotated(-deg_to_rad(controls.angles.y))
	if sling.launching():
		facing = sling.line.heading
	glide.start_hop(direction, facing)


func _rebound() -> void:
	feedback.rebound()


func _release_enemy() -> void:
	if sling.enemy_line != null:
		sling.drop_enemy()
		enemy_released.emit()


func _cut() -> void:
	var carved: bool = sling.swinging() and not sling.side_active()
	if sling.charging():
		controls.guard_steering()
	corrections.reset()
	sling.cut()
	if carved:
		movement_cut.emit()


func _trigger(down: bool) -> void:
	if sling.side_active() or sling.launching():
		return
	if down:
		corrections.reset()
		_place_view()
		var free: bool = sling.enemy_line == null
		sling.press(aim_point())
		if free and sling.enemy_line != null:
			controls.begin_tow()
		sling.aim_enemy(controls.angles)
		pace.refresh(sling)
		lock.clear()
		if sling.charging() and not controls.winding:
			controls.begin_windup()
	else:
		sling.release()


func aim_point() -> Vector3:
	var ray := -view.basis.z
	if sling.line != null:
		var hit: Vector3 = sling.pick(chamber, view.position, ray, 0, sling.max_anchor_distance)
		return hit if sling.can_reach(hit) else Vector3.INF
	return lock.resolve(
		chamber,
		targets.live if sling.enemy_line == null else null,
		view.position,
		ray,
		sling.max_anchor_distance,
		aim_assist_degrees,
		enemy_margin_multiplier
	)


func _physics_process(delta: float) -> void:
	look.step(controls, sling, delta)
	var lean: float = controls.read_feet(sling.charging())
	corrections.advance(delta)
	var dt: float = pace.scale * delta
	sling.aim_enemy(controls.angles, look.steer)
	if sling.enemy_line != null:
		# Preserve the cut window by slowing tow engagement with a lined-up throw.
		sling.enemy_line.clock_ratio = 1.0 if pace.aligned else 1.0 / pace.scale
	sling.advance(dt, lean)
	pace.record(glide.velocity.length(), dt)
	pace.refresh(sling, delta)
	targets.display()
	_place_view()
	if sling.line == null:
		aim_point()
	else:
		lock.clear()


func _place_view() -> void:
	view.position = FloorPlane.world_at(glide.point, eye_height)
	view.rotation_degrees = Vector3(controls.angles.x, controls.angles.y, 0)
