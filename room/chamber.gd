@tool
extends MeshInstance3D
## The box is visual. Its dimensions drive ray hits and the planar collision rectangle.
const FloorPlane = preload("res://player/floor_plane.gd")
const FINISH = preload("res://room/chamber.gdshader")

@export var dimensions := Vector3(22, 18, 36):
	set(value):
		dimensions = value.max(Vector3(12, 10, 14))
		if is_inside_tree():
			_refresh()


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
	# Start inside the room. The nearest exit plane is exactly the visible surface.
	var local := eye - position
	var distance := INF
	for axis in 3:
		if absf(ray[axis]) > 0.000001:
			var face := signf(ray[axis]) * dimensions[axis] * 0.5
			distance = minf(distance, (face - local[axis]) / ray[axis])
	var anchor := eye + ray * distance
	# Directly overhead or underfoot there is no horizontal pull.
	if FloorPlane.project(anchor - eye).length() < 0.05:
		return Vector3.INF
	return anchor
