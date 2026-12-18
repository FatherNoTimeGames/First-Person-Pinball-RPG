extends Node3D
## A mirrored pair of nonattacking dummies. Both use the same geometry.
const Pair = preload("res://enemies/pair.gd")
const PlaneXZ = preload("res://player/floor_plane.gd")
const FINISH = preload("res://enemies/shell.gdshader")
const COLORS := [Color("61ffb4"), Color("cf91ff")]
const LABELS := ["LIGHT", "HEAVY"]
@export_range(5, 160, 1) var light_kg := 16.0
@export_range(160, 2000, 10) var heavy_kg := 640.0
@export_range(0.5, 5.0, 0.05) var coasting_drag := 0.85
@export_range(0, 1, 0.05) var contact_rebound := 0.50
@export_group("Layout")
@export var left_start := Vector2(23, -4.25)
@export var right_start := Vector2(23, 4.25)
@export var swap_sides := false
@export_range(0.5, 1.5, 0.05) var radius := 1.0
@export_range(1.8, 3.0, 0.05) var target_height := 2.25
var live: Pair
var ghost: Pair
var models: Array[MeshInstance3D] = []


func _ready() -> void:
	live = Pair.new(self)
	ghost = Pair.new(self)
	var shape := CylinderMesh.new()
	shape.radial_segments = 32
	shape.height = target_height
	shape.bottom_radius = radius
	shape.top_radius = radius
	for i in 2:
		var model := MeshInstance3D.new()
		model.mesh = shape
		var finish := ShaderMaterial.new()
		finish.shader = FINISH
		finish.set_shader_parameter("tint", COLORS[i])
		finish.set_shader_parameter("height", target_height)
		model.material_override = finish
		model.name = LABELS[i]
		models.append(model)
		add_child(model)
		var label := Label3D.new()
		label.text = LABELS[i]
		label.position.y = target_height * 0.5 + 0.43
		label.modulate = COLORS[i]
		label.pixel_size = 0.0095
		label.font_size = 64
		label.outline_size = 13
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		model.add_child(label)


func reset(player) -> void:
	live.reset(player, self)
	display()


func display() -> void:
	for i in 2:
		models[i].position = PlaneXZ.world_at(live.bodies[i].point, target_height * 0.5)
