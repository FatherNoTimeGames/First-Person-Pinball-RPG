extends Control
## Shared drawing helpers for the single-grapple HUD.
const FloorPlane = preload("res://player/floor_plane.gd")
const INK := Color("0d1822ed")
const CHALK := Color("f2f8fb")
const SOFT := Color("b3c7d5")
const BEAM := Color("ceff67")
const ARC := Color("e6a8ff")
@export_range(0.2, 1.0, 0.05) var map_opacity: float = 0.9
var lab
var font := ThemeDB.fallback_font


func _process(_delta: float) -> void:
	queue_redraw()


func _label(word: String, p: Vector2, px: int, color: Color, centered := false) -> void:
	if centered:
		p.x -= 0.5 * font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, p.round(), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _panel(p: Vector2, w: float, h: float, fill: Color) -> void:
	draw_colored_polygon(
		PackedVector2Array(
			[
				p + Vector2(9, 0),
				p + Vector2(w, 0),
				p + Vector2(w, h - 9),
				p + Vector2(w - 9, h),
				p + Vector2(0, h),
				p + Vector2(0, 9)
			]
		),
		fill
	)


func _overhead(point: Vector2) -> Vector2:
	return Vector2(point.y, -point.x)


func _reticle(valid: bool) -> void:
	var center := size * 0.5
	var tint := Color("62ffbe") if valid else Color("ff795f")
	if valid:
		draw_circle(center, 10, INK, false, 4, true)
		draw_circle(center, 10, tint, false, 2, true)
	for d in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
		var dir: Vector2 = d if valid else d.rotated(PI * 0.25)
		var inner := 10 if valid else 3
		draw_line(center + dir * inner, center + dir * 16, INK, 4.0, true)
		draw_line(center + dir * inner, center + dir * 16, tint, 2.0, true)
	draw_circle(center, 3.4, INK, true, -1, true)
	draw_circle(center, 1.9, tint, true, -1, true)


func _edge_point(world: Vector3) -> Vector2:
	# Work in camera space when behind the eye. Perspective would mirror the direction.
	var local: Vector3 = lab.view.to_local(world)
	var d := Vector2(local.x, -local.y)
	if d.length_squared() < 0.00001:
		d = Vector2.DOWN
	var limits := size * 0.5 - Vector2(48, 148)
	return size * 0.5 + d / maxf(absf(d.x) / limits.x, absf(d.y) / limits.y)


func _visible(point: Vector3) -> bool:
	return (
		not lab.view.is_position_behind(point)
		and Rect2(Vector2(24, 24), size - Vector2(48, 150)).has_point(
			lab.view.unproject_position(point)
		)
	)


func _laser(end: Vector2) -> void:
	var world := FloorPlane.world_at(end, lab.eye_height)
	var in_view := _visible(world)
	var hit: Vector2 = lab.view.unproject_position(world) if in_view else _edge_point(world)
	if in_view:
		var p := Vector2(size.x * 0.5, size.y - 104)
		if not lab.sling.swinging():
			draw_line(p, hit, Color("18250799"), 5.0, true)
			draw_line(p, hit, BEAM, 2.3, true)
		for radius in [19.0, 22.0]:
			draw_circle(hit, radius, INK, false, 2.5, true)
		draw_circle(hit, 20.5, BEAM, false, 2.5, true)
	else:
		if lab.view.is_position_behind(world):
			var tag := Vector2(clampf(hit.x, 72, size.x - 72), hit.y)
			_panel(tag - Vector2(54, 17), 108, 34, INK)
			_label("BEHIND", tag + Vector2(0, 5), 14, BEAM, true)
			return
		var dir := (hit - size * 0.5).normalized()
		var side := dir.orthogonal() * 9.0
		draw_circle(hit, 19, INK, true, -1, true)
		draw_colored_polygon(
			PackedVector2Array([hit + dir * 13, hit - dir * 8 + side, hit - dir * 8 - side]), BEAM
		)


func _ground_path(points: PackedVector2Array, color: Color, dashed: bool) -> void:
	var camera: Camera3D = lab.view
	for i in range(1, points.size()):
		var a := FloorPlane.world_at(points[i - 1], 0.08)
		var b := FloorPlane.world_at(points[i], 0.08)
		var da := -camera.to_local(a).z
		var db := -camera.to_local(b).z
		if maxf(da, db) < 0.35:
			continue
		if da < 0.35:
			a = a.lerp(b, (0.35 - da) / (db - da))
		elif db < 0.35:
			b = b.lerp(a, (0.35 - db) / (da - db))
		var u := camera.unproject_position(a)
		var v := camera.unproject_position(b)
		if u.distance_squared_to(v) < 0.001:
			continue
		if dashed:
			draw_dashed_line(u, v, INK, 5, 12)
			draw_dashed_line(u, v, color, 2.6, 12)
		else:
			draw_line(u, v, Color(INK, 0.72), 6.0, true)
			draw_line(u, v, color, 3.3, true)
			if i == points.size() - 1:
				draw_circle(v, 5.0, color, true, -1, true)
