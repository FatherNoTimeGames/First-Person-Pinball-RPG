@tool
extends MeshInstance3D
## Fixed surfaces and aim tests share the dimensions shown in the Inspector.
const FloorPlane = preload("res://player/floor_plane.gd")
const FINISH = preload("res://room/chamber.gdshader")

const BumperField = preload("res://room/bumper_field.gd")
const BUMPER_FINISH = preload("res://room/bumper.gdshader")

@export var dimensions := Vector3(84, 18, 156):
	set(value):
		dimensions = value.max(Vector3(12, 10, 14))
		if is_inside_tree():
			_refresh()

@export_group("Bumpers")
@export var bumpers_enabled := true:
	set(value):
		bumpers_enabled = value
		if is_inside_tree():
			_refresh()
@export_range(1.0, 5.0, 0.1) var bumper_radius := 2.5:
	set(value):
		bumper_radius = value
		if is_inside_tree():
			_refresh()
@export_range(0.6, 6.0, 0.1) var bumper_height := 3.2:
	set(value):
		bumper_height = value
		if is_inside_tree():
			_refresh()
## Each pair is (metres down the room, metres either side of the center lane).
@export var bumper_pairs := PackedVector2Array(
	[
		Vector2(24, 13),
		Vector2(50, 20),
		Vector2(76, 8),
		Vector2(92, 22),
		Vector2(118, 15),
		Vector2(140, 30)
	]
):
	set(value):
		bumper_pairs = value
		if is_inside_tree():
			_refresh()

var field: BumperField


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	position = Vector3(0.0, dimensions.y * 0.5, -dimensions.z * 0.5)
	var box := BoxMesh.new()
	box.size = dimensions
	var finish := ShaderMaterial.new()
	finish.shader = FINISH
	finish.set_shader_parameter("room_size", dimensions)
	box.material = finish
	mesh = box
	for child in get_children():
		if child.has_meta("stencil"):
			child.queue_free()
	_build_bumpers()
	for side in [-1, 1]:
		var z: float = side * (dimensions.z * 0.5 - 0.035)
		var yaw: float = PI if side == 1 else 0.0
		var half_height := dimensions.y * 0.5
		var offset_x := dimensions.x * 0.245
		var label_size := minf(0.020, dimensions.x * 0.00095)
		for direction in [-1, 1]:
			var word := "LEFT" if direction == side else "RIGHT"
			var tint := Color("10252d") if direction < 0 else Color("352717")
			_mark(word, Vector3(direction * offset_x, 3.22 - half_height, z), yaw, label_size, tint)
		_mark(
			"A   /   0 1" if side == -1 else "B   /   0 1",
			Vector3(0, 5.2 - half_height, z),
			yaw,
			0.014,
			Color.WHITE
		)
		for i in int(dimensions.z / 6.0):
			var offset := Vector3(
				side * (dimensions.x * 0.5 - 0.04),
				1.9 - half_height,
				dimensions.z * 0.5 - 3 - 6 * i
			)
			_mark("%02d" % (i + 1), offset, -side * PI * 0.5, 0.016, Color("d3dce3"))


func _build_bumpers() -> void:
	var pairs := bumper_pairs if bumpers_enabled else PackedVector2Array()
	field = BumperField.new(pairs, dimensions, bumper_radius, bumper_height)
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = field.radius
	cylinder.bottom_radius = field.radius
	cylinder.height = field.height
	cylinder.radial_segments = 96
	cylinder.rings = 1
	var finish := ShaderMaterial.new()
	finish.shader = BUMPER_FINISH
	finish.set_shader_parameter("height", field.height)
	finish.set_shader_parameter("body_radius", field.radius)
	cylinder.material = finish
	for center in field.centers:
		var bumper := MeshInstance3D.new()
		bumper.mesh = cylinder
		bumper.position = FloorPlane.world_at(center, field.height * 0.5) - position
		bumper.set_meta("stencil", true)
		add_child(bumper)


func _mark(word: String, at: Vector3, yaw: float, scale_per_pixel: float, tint: Color) -> void:
	var label := Label3D.new()
	label.text = word
	label.pixel_size = scale_per_pixel
	label.font_size = 96
	label.outline_size = 0
	label.modulate = tint
	label.position = at
	label.rotation.y = yaw
	label.set_meta("stencil", true)
	add_child(label)


func hit(eye: Vector3, ray: Vector3) -> Vector3:
	# Pick the first visible surface, including the exposed tops of low bumpers.
	var local := eye - position
	var distance := field.aim_distance(eye, ray)
	for axis in 3:
		if absf(ray[axis]) > 0.000001:
			var face := signf(ray[axis]) * dimensions[axis] * 0.5
			distance = minf(distance, (face - local[axis]) / ray[axis])
	var anchor := eye + ray * distance
	# Directly overhead or underfoot there is no horizontal pull.
	if FloorPlane.project(anchor - eye).length() < 0.05:
		return Vector3.INF
	return anchor
